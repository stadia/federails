# typed: true
# rbs_inline: enabled

# Processes incoming Block activities
module Fedipub
  module ActivityHandlers
    class BlockHandler
      def self.perform(activity) # rubocop:disable Naming/PredicateMethod
        actor = Fedipub::Actor.find_or_create_by_federation_url(activity['actor'])
        target_url = activity['object'].is_a?(Hash) ? activity['object']['id'] : activity['object']
        blocked_actor = Fedipub::Actor.find_or_create_by_federation_url(target_url)

        Fedipub::Block.find_or_create_by!(actor: actor, blocked_actor: blocked_actor)

        Fedipub::Following.where(actor: actor, target_actor: blocked_actor)
                          .or(Fedipub::Following.where(actor: blocked_actor, target_actor: actor))
                          .destroy_all

        true
      end
    end
  end
end
