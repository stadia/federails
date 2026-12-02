# Processes incoming Follow activities
module Fedipub
  module ActivityHandlers
    class FollowHandler
      def self.perform(activity)
        Fediverse::Inbox::FollowHandler.handle_create_follow_request(activity)
      end
    end
  end
end
