# Processes incoming Undo activities for Delete activities
module Fedipub
  module ActivityHandlers
    class UndoDeleteHandler
      def self.perform(activity)
        Fediverse::Inbox::DeleteHandler.handle_undelete_request(activity)
      end
    end
  end
end
