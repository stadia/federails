# typed: true
# rbs_inline: enabled

# Processes incoming Accept activities for Follows
module Fedipub
  module ActivityHandlers
    class AcceptFollowHandler
      # Marks a pending Following as accepted when the target actor confirms.
      #: (Hash[String, untyped]) -> Fedipub::Activity?
      # rubocop:disable-next Metrics/AbcSize, Metrics/MethodLength
      def self.perform(activity)
        original_activity = Fediverse::Request.dereference(activity['object'])
        unless original_activity
          Fedipub.logger.warn { "Follow activity could not be dereferenced: #{activity['object']}" }
          return
        end

        actor = Fedipub::Actor.find_or_create_by_object(original_activity['actor'])
        target_actor = Fedipub::Actor.find_or_create_by_object(original_activity['object'])
        raise 'Follow not accepted by target actor but by someone else' if activity['actor'] != target_actor.federated_url

        follow = Fedipub::Following.find_by(actor: actor, target_actor: target_actor)
        unless follow
          Fedipub.logger.warn do
            "Follow not found for #{actor.federated_url} -> #{target_actor.federated_url}. " \
              "Original activity id: #{activity['object']}"
          end
          return
        end

        follow_activity = follow.follow_activity
        unless follow_activity
          Fedipub.logger.warn do
            "Follow activity not found for #{actor.federated_url} -> #{target_actor.federated_url}. " \
              "Original activity id: #{activity['object']}"
          end
          return
        end

        follow.accept!(follow_activity: follow_activity)
      end
    end
  end
end
