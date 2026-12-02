module Fedipub
  module Rails
    module Server
      class ApprovalStampsController < Fedipub::Rails::ServerController
        def show
          @approval_stamp = Fedipub::ApprovalStamp.find_by!(uuid: params['id'])
          authorize @approval_stamp, policy_class: Fedipub::Server::ApprovalStampPolicy
          render_serialized(Fedipub::Server::ApprovalStampResource, @approval_stamp, content_type: Mime[:activitypub])
        end
      end
    end
  end
end
