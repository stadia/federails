module Fedipub
  module Rails
    module Server
      class ApprovalStampsController < Fedipub::Rails::ServerController
        def show
          @approval_stamp = Fedipub::ApprovalStamp.find_by!(uuid: params['id'])
          respond_to do |format|
            format.activitypub
          end
        end
      end
    end
  end
end
