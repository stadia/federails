# Processes incoming Delete activities
module Fedipub
  module ActivityHandlers
    class DeleteHandler
      def self.perform(activity)
        Fediverse::Inbox::DeleteHandler.handle_delete_request(activity)
      end
    end
  end
end
