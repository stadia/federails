# typed: false
# rbs_inline: enabled

module Fedipub
  # Concern to include in models that acts as actors.
  #
  # Actors can be anything; they authors content _via_ their _outbox_ and receive content in their _inbox_.
  # Actors can follow and be followed by each other
  #
  # By default, when an entry is created on models using this concern, a _local_ `Fedipub::Actor` will be created.
  #
  # See also:
  #  - https://www.w3.org/TR/activitypub/#actor-objects
  #
  # ## Usage
  #
  # Include the concern in an existing model:
  #
  # ```rb
  # class User < ApplicationRecord
  #   include Fedipub::ActorEntity
  #   acts_as_fedipub_actor options
  # end
  # ```
  module ActorEntity
    extend ActiveSupport::Concern
    include Fedipub::Concerns::GenericActorEntity

    included do
      has_one :fedipub_actor, class_name: 'Fedipub::Actor', as: :entity, dependent: false

      after_create :create_fedipub_actor, if: lambda {
        raise("Entity not configured for #{self.class.name}. Did you use \"acts_as_fedipub_actor\"?") unless Fedipub.actor_entity? self

        Fedipub.actor_entity(self)[:auto_create_actors]
      }
      after_update :create_fedipub_update_activity
      before_destroy :tombstone_fedipub_actor!
    end

    private

    #: () -> Fedipub::Actor
    def create_fedipub_actor
      Fedipub::Actor.create_with(local: create_fedipub_actor_as_local?).find_or_create_by!(entity: self)
    end

    #: () -> Fedipub::Activity?
    def create_fedipub_update_activity
      return unless fedipub_actor&.local?
      return if fedipub_actor.tombstoned?

      Fedipub::Activity.create!(actor: fedipub_actor, action: 'Update', entity: fedipub_actor)
    end

  end
end
