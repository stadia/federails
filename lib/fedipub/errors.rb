module Fedipub
  module Errors
    class BadSignature < StandardError; end
    class NoActivityPubError < StandardError; end
    class NotACollection < StandardError; end
    class NotFoundError < StandardError; end
    class TombstonedError < StandardError; end
    class UnhandledResponseStatus < StandardError; end
  end
end
