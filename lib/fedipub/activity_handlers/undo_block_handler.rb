# typed: true
# rbs_inline: enabled

# Processes incoming Undo activities for Block activities
module Fedipub
  module ActivityHandlers
    class UndoBlockHandler
      def self.perform(activity) # rubocop:disable Naming/PredicateMethod
        object = activity['object']
        actor = Fedipub::Actor.find_or_create_by_federation_url(activity['actor'])
        target_url = if object.is_a?(Hash)
                       object['object'].is_a?(Hash) ? object['object']['id'] : object['object']
                     end
        return false unless target_url

        blocked_actor = Fedipub::Actor.find_or_create_by_federation_url(target_url)

        block = Fedipub::Block.find_by(actor: actor, blocked_actor: blocked_actor)
        return false unless block

        block.destroy!
        true
      end
    end
  end
end
