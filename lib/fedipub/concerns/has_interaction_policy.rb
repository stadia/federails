require 'active_support'
require 'active_support/concern'

module Fedipub
  module Concerns
    module HasInteractionPolicy
      extend ActiveSupport::Concern

      included do
        mattr_accessor :automatic_quote_approvals, instance_writer: false
        mattr_accessor :manual_quote_approvals, instance_writer: false

        def self.automatically_approve_quotes_from(arg)
          self.automatic_quote_approvals = arg
        end

        def self.manually_approve_quotes_from(arg)
          self.manual_quote_approvals = arg
        end
      end

      def interaction_policy # rubocop:todo Metrics/MethodLength
        autoquote = automatic_quote_approval_policy
        manualquote = manual_quote_approval_policy
        context = interaction_policy_context(
          automatically_approves_quotes: autoquote.present?,
          manually_approves_quotes:      manualquote.present?
        )
        policy = {
          canQuote: {
            automaticApproval: autoquote,
            manualApproval:    manualquote,
          }.compact_blank,
        }.compact_blank
        {
          '@context':        context,
          interactionPolicy: policy,
        }.compact_blank
      end

      private

      def automatic_quote_approval_policy
        # Try to call as method, or use static value, or if neither, default to own URL
        # in automatic, which means disallow all quotes.
        #
        # See https://codeberg.org/fediverse/fep/src/branch/main/fep/044f/fep-044f.md#advertising-a-quote-policy
        Array(resolve_quote_approvals(automatic_quote_approvals) || (manual_quote_approval_policy.present? ? nil : fedipub_actor.federated_url)).compact_blank
      end

      def manual_quote_approval_policy
        # Try to call as method, or use static value, or if neither, default to nil
        Array(resolve_quote_approvals(manual_quote_approvals)).compact_blank
      end

      # A callable policy is evaluated for each object; a nil result means "nobody", not the callable itself
      def resolve_quote_approvals(setting)
        setting.respond_to?(:call) ? setting.call(self) : setting
      end

      def interaction_policy_context(automatically_approves_quotes: false, manually_approves_quotes: false) # rubocop:todo Metrics/MethodLength
        {
          gts:               'https://gotosocial.org/ns#',
          interactionPolicy: {
            '@id':   'gts:interactionPolicy',
            '@type': '@id',
          },
          canQuote:          if automatically_approves_quotes || manually_approves_quotes
                               {
                                 '@id':   'gts:canQuote',
                                 '@type': '@id',
                               }
                             end,
          automaticApproval: if automatically_approves_quotes
                               {
                                 '@id':   'gts:automaticApproval',
                                 '@type': '@id',
                               }
                             end,
          manualApproval:    if manually_approves_quotes
                               {
                                 '@id':   'gts:manualApproval',
                                 '@type': '@id',
                               }
                             end,
        }.compact
      end
    end
  end
end
