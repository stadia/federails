# Processes incoming Accept activities for Follows
module Fedipub
  module ActivityHandlers
    class AcceptFollowHandler
      def self.perform(activity)
        original_activity = Fediverse::Request.dereference(activity['object'])

        actor        = Fedipub::Actor.find_or_create_by_object original_activity['actor']
        target_actor = Fedipub::Actor.find_or_create_by_object original_activity['object']
        raise 'Follow not accepted by target actor but by someone else' if activity['actor'] != target_actor.federated_url

        follow = Fedipub::Following.find_by actor: actor, target_actor: target_actor
        follow.accept!
      end
    end
  end
end
