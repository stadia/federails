# rbs_inline: enabled

module Fedipub
  module Server
    class ApprovalStampResource < BaseResource
      attribute :@context do
        Fedipub::SerializerSupport.json_ld_context(additional: Fedipub::ApprovalStamp::JSONLD_CONTEXT)
      end

      attribute :type, &:approval_type
      attribute :id, &:federated_url
      attribute :attributedTo do |approval_stamp|
        approval_stamp.fedipub_actor.federated_url
      end
      attribute :interactingObject, &:interacting_object_url
      attribute :interactionTarget do |approval_stamp|
        approval_stamp.interaction_target.federated_url
      end
    end
  end
end
