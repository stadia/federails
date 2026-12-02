require 'active_support'
require 'active_support/concern'

module Fedipub
  module Concerns
    # Concern used internally to add QuoteRequest method to activities.
    #
    # Not for use by client apps, this is just an internal concern to split up the code.
    module QuoteRequest
      extend ActiveSupport::Concern

      def accept_quote_request! # rubocop:disable Metrics/MethodLength
        # Create approval stamp
        stamp = Fedipub::ApprovalStamp.create!(
          approval_type:          'QuoteAuthorization',
          fedipub_actor:          entity.fedipub_actor,
          interaction_target:     entity,
          interacting_object_url: instrument
        )

        # Send the accept with the stamp URL as the `result`
        Activity.create!(
          actor:  entity.fedipub_actor,
          action: 'Accept',
          entity: self,
          to:     [actor.federated_url],
          result: stamp.federated_url
        )
      end

      def reject_quote_request!
        # No stamp needed, just send the rejection
        Activity.create!(
          actor:  entity.fedipub_actor,
          action: 'Reject',
          entity: self,
          to:     [actor.federated_url]
        )
      end
    end
  end
end
