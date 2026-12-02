# Processes incoming Accept activities for Follows
module Fedipub
  module ActivityHandlers
    class AcceptFollowHandler
      def self.perform(activity)
        Fediverse::Inbox::FollowHandler.handle_accept_follow_request(activity)
      end
    end
  end
end
