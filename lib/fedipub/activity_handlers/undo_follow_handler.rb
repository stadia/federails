# Processes incoming Undo activities for Follow activities
module Fedipub
  module ActivityHandlers
    class UndoFollowHandler
      def self.perform(activity)
        Fediverse::Inbox::FollowHandler.handle_undo_follow_request(activity)
      end
    end
  end
end
