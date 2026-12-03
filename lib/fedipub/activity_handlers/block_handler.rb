# Processes incoming Block activities.
#
# C2S outbox API will check actor identity before this handler is called, so we
# don't check permissions here.
#
# Needs registering with C2S outbox API, when we have that implemented:
# `register_handler 'Block', '*', Fedipub::ActivityHandlers::BlockHandler, :perform`
module Fedipub
  module ActivityHandlers
    class BlockHandler
      def self.perform(activity)
        actor         = Fedipub::Actor.find_or_create_by_object activity['actor']
        blocked_actor = Fedipub::Actor.find_or_create_by_object activity['object']
        actor.block! blocked_actor
      end
    end
  end
end
