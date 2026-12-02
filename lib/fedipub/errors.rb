# typed: true
# rbs_inline: enabled

module Fedipub
  module Errors
    class BadSignature < StandardError; end
    class NoActivityPubError < StandardError; end
    class NotACollection < StandardError; end
    class NotFoundError < StandardError; end
    class TombstonedError < StandardError; end

    # The response did not match the expected status, or a collection resource was missing.
    class UnhandledResponseStatus < StandardError
      # @return [Integer, nil] HTTP status, or nil when no response status was supplied (e.g. Collection)
      #: Integer?
      attr_reader :status

      def initialize(message = nil, status: nil)
        @status = status
        super(message)
      end
    end
  end
end
