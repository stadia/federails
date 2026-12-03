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
