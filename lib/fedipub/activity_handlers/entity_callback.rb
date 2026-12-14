# typed: true
# rbs_inline: enabled

module Fedipub
  module ActivityHandlers
    # Runs a DataEntity callback for an incoming activity, shared by the Like and Announce handlers
    module EntityCallback
      class << self
        def run(entity, callback_name, actor)
          previous_actor = entity.current_fedipub_activity_actor
          entity.current_fedipub_activity_actor = actor
          entity.run_callbacks(callback_name) { true }
        ensure
          entity.current_fedipub_activity_actor = previous_actor
        end

        # Whether the entity's owner blocks the actor, given as its federated URL
        def blocked?(entity, actor_url)
          actor = Fedipub::Actor.find_by(federated_url: actor_url)
          return false unless actor

          entity.fedipub_actor&.blocks?(actor) || false
        end

        def resolve_target_entity(object)
          entity = Fedipub::Utils::Object.find_or_initialize(object)
          return unless entity.is_a?(Fedipub::DataEntity) && entity.persisted?

          entity
        rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid
          nil
        end
      end
    end
  end
end
