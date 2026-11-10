# Processes incoming Undo activities for Follow activities
module Fedipub
  module ActivityHandlers
    class UndoFollowHandler
      def self.perform(activity)
        original_activity = activity['object']

        actor        = Fedipub::Actor.find_or_create_by_object original_activity['actor']
        target_actor = Fedipub::Actor.find_or_create_by_object original_activity['object']

        follow = Fedipub::Following.find_by actor: actor, target_actor: target_actor
        follow&.destroy
      end
    end
  end
end
