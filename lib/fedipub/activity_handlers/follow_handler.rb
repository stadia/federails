# Processes incoming Follow activities
module Fedipub
  module ActivityHandlers
    class FollowHandler
      def self.perform(activity)
        actor        = Fedipub::Actor.find_or_create_by_object activity['actor']
        target_actor = Fedipub::Actor.find_or_create_by_object activity['object']
        return if target_actor.blocks?(actor)

        Fedipub::Following.create! actor: actor, target_actor: target_actor, federated_url: activity['id']
      end
    end
  end
end
