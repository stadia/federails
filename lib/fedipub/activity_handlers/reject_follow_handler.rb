# typed: true
# rbs_inline: enabled

# Processes incoming Reject activities for Follows
module Fedipub
  module ActivityHandlers
    class RejectFollowHandler
      # Destroys a pending Following when the target actor rejects the request.
      # AP Section 7.7: MUST NOT add to Following collection on Reject.
      #: (Hash[String, untyped]) -> Fedipub::Following?
      def self.perform(activity)
        original_activity = Fediverse::Request.dereference(activity['object'])
        unless original_activity
          Fedipub.logger.warn { "Follow activity could not be dereferenced for reject: #{activity['object']}" }
          return
        end

        actor = Fedipub::Actor.find_or_create_by_object(original_activity['actor'])
        target_actor = Fedipub::Actor.find_or_create_by_object(original_activity['object'])
        raise 'Follow not rejected by target actor but by someone else' if activity['actor'] != target_actor.federated_url

        follow = Fedipub::Following.pending.find_by(actor: actor, target_actor: target_actor)
        follow&.destroy
      end
    end
  end
end
