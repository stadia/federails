# typed: false
# rbs_inline: enabled

require 'fediverse/inbox'

module Fedipub
  # Model concern to include in models for which data is pushed to the Fediverse and comes from the Fediverse.
  #
  # Once included, an activity will automatically be created upon
  #   - entity creation
  #   - entity updates
  #
  # Also, when properly configured, a handler is registered to transform incoming objects and create/update entities
  # accordingly.
  #
  # ## Pre-requisites
  #
  # Model should have the following methods:
  #  - `to_activitypub_object`, returning a valid ActivityPub object
  #  - `self.from_activitypub_object`, returning a hash of valid attributes from a hash of incoming data
  #
  #  Table needs at least:
  #  - `t.string :federated_url, null: true, default: nil`
  #  - `t.references :fedipub_actor, foreign_key: true, null: true, default: nil
  #
  # Model must have the following attributes:
  # ```rb
  # add_column :posts, :federated_url, :string, null: true, default: nil
  # add_reference :posts, :fedipub_actor, foreign_key: true, null: true, default: nil
  # ```
  #
  # ## Usage
  #
  # Include the concern in an existing model:
  #
  # ```rb
  # class Post < ApplicationRecord
  #   include Fedipub::DataEntity
  #   acts_as_fedipub_data options
  #
  #   # This will be called when a Delete activity comes for the entry. As we don't know how you want to handle it,
  #   # you'll have to implement the behavior yourself.
  #   on_fedipub_delete_requested :do_something
  #
  #   # This will be called when a Undo activity comes for the entry. The easiest way to handle this case is to re-fetch
  #   # the entity
  #   on_fedipub_undelete_requested :do_something_else
  #
  #   def to_activitypub_object
  #     Fedipub::DataTransformer::Note.to_federation self,
  #                                                    content: content,
  #                                                    name:    title
  #   end
  #
  #   # Creates a hash of attributes from incoming Note
  #   def self.from_activitypub_object(hash)
  #     {
  #       title:   hash['name'] || 'A post',
  #       content: hash['content'],
  #     }
  #   end
  # end
  # ```
  #
  # **If your model has a mechanism for soft deletion:**
  # - you can specify some methods names to handle it in Fedipub responses:
  # - you will need to send the delete activity yourself
  #
  # ```rb
  # acts_as_fedipub_data handles: 'Note',
  #                        ...,
  #                        soft_deleted_method: :deleted?
  #                        soft_delete_date_method: :deleted_at
  #
  # on_fedipub_delete_requested :soft_delete!
  # on_fedipub_undelete_requested :restore_remote_entity!
  #
  # # Method you use to soft-delete entities
  # def soft_delete!
  #   update deleted_at: time.current
  #
  #   send_fedipub_activity 'Delete' unless local_fedipub_entity?
  # end
  #
  # # Method you use to restore soft-deleted entities
  # def restore!
  #   update deleted_at: nil
  #
  #   if local_fedipub_entity?
  #     delete_activity =  Activity.find_by action: 'Delete', entity: self
  #     send_fedipub_activity 'Undo', entity: delete_activity, actor: fedipub_actor if delete_activity.present?
  #   end
  # end
  #
  # def restore_remote_entity!
  #   self.deleted_at: nil
  #   fedipub_sync!
  #   save!
  # end
  # ```
  module DataEntity
    extend ActiveSupport::Concern
    include Fedipub::Concerns::GenericDataEntity

    # Class methods automatically included in the concern.
    module ClassMethods
      # Creates or updates entity based on the ActivityPub activity
      #
      # @param activity_hash_or_id [Hash, String] Dereferenced activity hash or ID
      #
      # @return [self]
      def handle_incoming_fediverse_data(activity_hash_or_id)
        activity = Fediverse::Request.dereference(activity_hash_or_id)
        object = Fediverse::Request.dereference(activity['object'])

        entity = Fedipub::Utils::Object.find_or_create!(object)

        if activity['type'] == 'Update'
          entity.assign_attributes entity.class.from_activitypub_object(object)

          # Use timestamps from attributes
          entity.save! touch: false
        end

        entity
      end

      def find_untombstoned_by!(**params)
        configuration = Fedipub.data_entity_configuration(self)
        entity = find_by!(**params)

        raise Fedipub::Errors::TombstonedError if configuration[:soft_deleted_method] && entity.send(configuration[:soft_deleted_method])

        entity
      end
    end

    included do
      belongs_to :fedipub_actor, class_name: 'Fedipub::Actor'

      scope :local_fedipub_entities, -> { where federated_url: nil }
      scope :distant_fedipub_entities, -> { where.not(federated_url: nil) }

      before_validation :set_fedipub_actor
      after_create -> { create_fedipub_activity 'Create' }
      after_update -> { create_fedipub_activity 'Update' }, unless: :fedipub_tombstoned?
      after_destroy -> { create_fedipub_activity 'Delete' }
    end

    # Computed value for the federated URL
    #
    # @return [String]
    def federated_url
      return nil unless send(fedipub_data_configuration[:should_federate_method])
      return attributes['federated_url'] if attributes['federated_url'].present?

      path_segment = Fedipub.data_entity_configuration(self)[:route_path_segment]
      url_param = Fedipub.data_entity_configuration(self)[:url_param]
      Fedipub::Engine.routes.url_helpers.server_published_url(publishable_type: path_segment, id: send(url_param))
    end

    def fedipub_sync!
      if local_fedipub_entity?
        Fedipub.logger.info { "Ignored attempt to sync a local #{self.class.name}" }
        return false
      end

      object = Fediverse::Request.dereference(federated_url)

      update! self.class.from_activitypub_object(object)
    end

    private

    # Lifecycle activities (Create/Update/Delete) are auto-fired by callbacks on
    # the entity itself, and a QuoteRequest is stored on our local entity by the
    # distant actor asking to quote it, so their deliverability depends on the
    # entity's locality. Social activities (Like/Dislike/Announce/Undo/...) are
    # initiated by the actor and may target a remote entity we received from
    # the Fediverse — those must be gated by the actor's locality instead.
    LIFECYCLE_FEDIPUB_ACTIONS = %w[Create Update Delete QuoteRequest].freeze
    private_constant :LIFECYCLE_FEDIPUB_ACTIONS

    def create_fedipub_activity(action, actor: fedipub_actor, to: nil, cc: nil, instrument: nil, result: nil)
      ensure_fedipub_configuration!
      return unless fedipub_activity_deliverable?(action, actor)

      Activity.create! actor: actor, action: action, entity: self, to: to, cc: cc, instrument: instrument, result: result
    end

    #: (String, Fedipub::Actor?) -> bool
    def fedipub_activity_deliverable?(action, actor)
      if LIFECYCLE_FEDIPUB_ACTIONS.include?(action)
        local_fedipub_entity? && send(fedipub_data_configuration[:should_federate_method])
      else
        actor&.local? && federated_url.present?
      end
    end
  end
end
