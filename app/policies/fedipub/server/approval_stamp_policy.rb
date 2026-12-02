module Fedipub
  module Server
    class ApprovalStampPolicy < Fedipub::FedipubPolicy
      def show?
        true
      end
    end
  end
end
