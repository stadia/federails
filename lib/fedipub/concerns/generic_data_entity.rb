# typed: false
# rbs_inline: enabled

module Fedipub
  module Concerns
    # Concern to include in models that acts as data entities.
    #
    # Do not include directly; use Fedipub::DataEntity instead, which includes this and adds
    # ActiveRecord and Rails-specific code
    module GenericDataEntity
      extend ActiveSupport::Concern

      include Fedipub::Concerns::HandlesDeleteRequests
      include Fedipub::Concerns::Likeable
      include Fedipub::Concerns::Announceable

      # Class methods automatically included in the concern.
      module ClassMethods
        # Configures the mapping between entity and Fediverse
        #
        # @param actor_entity_method [Symbol] Method returning an object responding to 'fedipub_actor', for local content
        # @param url_param [Symbol] Column name of the object ID that should be used in URLs. Defaults to +:id+
        # @param route_path_segment [Symbol] Segment used in Fedipub routes to display the ActivityPub representation.
        #   Defaults to the pluralized, underscored class name
        # @param handles [String] Type of ActivityPub object handled by this entity type
        # @param with [Symbol] Self class method that will handle incoming objects. Defaults to +:handle_incoming_fediverse_data+
        # @param filter_method [Symbol] Self class method that determines if an incoming object should be handled. Note
        #   that the first model for which this method returns true will be used. If left empty, the model CAN be selected,
        #   so define them if many models handle the same data type.
        # @param should_federate_method [Symbol] method to determine if an object should be federated. If the method returns false,
        #   no create/update activities will happen, and object will not be accessible at federated_url. Defaults to a method
        #   that always returns true.
        # @param soft_deleted_method [Symbol, nil] If the model uses a soft-delete mechanism, this is the method to check
        #   if entity is soft-deleted. This is not required by the spec but greatly encouraged as the app will return a 410
        #   response with a Tombstone object instead of an 404 error.
        # @param soft_delete_date_method [Symbol, nil] Method to get the date of the soft-deletion
        #
        # @example
        #   acts_as_fedipub_data handles: 'Note', with: :note_handler, route_path_segment: :articles, actor_entity_method: :user
        def acts_as_fedipub_data(
          handles:,
          with: :handle_incoming_fediverse_data,
          route_path_segment: nil,
          actor_entity_method: nil,
          url_param: :id,
          filter_method: nil,
          should_federate_method: :default_should_federate?,
          soft_deleted_method: nil,
          soft_delete_date_method: nil
        )
          route_path_segment ||= name.pluralize.underscore

          Fedipub::Configuration.register_data_type self,
                                                    route_path_segment:      route_path_segment,
                                                    actor_entity_method:     actor_entity_method,
                                                    url_param:               url_param,
                                                    handles:                 handles,
                                                    with:                    with,
                                                    filter_method:           filter_method,
                                                    should_federate_method:  should_federate_method,
                                                    soft_deleted_method:     soft_deleted_method,
                                                    soft_delete_date_method: soft_delete_date_method

          # NOTE: Delete activities cannot be handled like this as we can't be sure to have the object's type
          Fediverse::Inbox.register_handler 'Create', handles, self, with
          Fediverse::Inbox.register_handler 'Update', handles, self, with
        end

        # Instantiates a new instance from an ActivityPub object
        #: (Hash) -> self
        def new_from_activitypub_object(activitypub_object)
          new from_activitypub_object(activitypub_object)
        end

        # Creates or updates entity based on the ActivityPub activity
      end

      # Check whether the entity was created locally or comes from the Fediverse
      #: -> bool
      def local_fedipub_entity?
        attributes['federated_url'].blank?
      end

      #: -> bool
      def fedipub_tombstoned?
        fedipub_data_configuration[:soft_deleted_method] ? send(fedipub_data_configuration[:soft_deleted_method]) : false
      end

      #: -> DateTime?
      def fedipub_tombstoned_at
        fedipub_data_configuration[:soft_delete_date_method] ? send(fedipub_data_configuration[:soft_delete_date_method]) : nil
      end

      #: () -> Hash[Symbol, untyped]
      def fedipub_data_configuration
        Fedipub.data_entity_configuration(self)
      end

      # Returns additional reply recipients that should be included in the
      # addressing when federating this entity. Override in models that represent
      # replies (e.g., comments on remote posts) to ensure the original author
      # receives the reply.
      #
      # @note The returned URLs are inserted directly into the +cc+ field and
      #   delivered via NotifyInboxJob. Ensure values come from trusted sources
      #   to prevent open federation or SSRF vectors.
      #: -> Array[String]
      def federation_reply_recipients
        []
      end

      private

      #: () -> Fedipub::Actor?
      def set_fedipub_actor
        return fedipub_actor if fedipub_actor.present?

        self.fedipub_actor = send(fedipub_data_configuration[:actor_entity_method])&.fedipub_actor if fedipub_data_configuration[:actor_entity_method]

        raise 'Cannot determine actor from configuration' unless fedipub_actor
      end

      #: () -> void
      def ensure_fedipub_configuration!
        raise("Entity not configured for #{self.class.name}. Did you use \"acts_as_fedipub_data\"?") unless Fedipub.data_entity? self
      end

      #: () -> bool
      def default_should_federate?
        true
      end
    end
  end
end
