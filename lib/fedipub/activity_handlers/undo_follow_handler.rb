# typed: true
# rbs_inline: enabled

# Processes incoming Undo activities for Follow activities
module Fedipub
  module ActivityHandlers
    class UndoFollowHandler
      # Destroys a Following record when the follower undoes their Follow.
      #: (Hash[String, untyped]) -> Fedipub::Following?
      def self.perform(activity)
        original_activity = activity['object']
        original_activity = Fediverse::Request.dereference(original_activity) if original_activity.is_a?(String)
        return unless original_activity

        actor = Fedipub::Actor.find_or_create_by_object(original_activity['actor'])
        target_actor = Fedipub::Actor.find_or_create_by_object(original_activity['object'])

        follow = Fedipub::Following.find_by(actor: actor, target_actor: target_actor)
        follow&.destroy
      end
    end
  end
end
