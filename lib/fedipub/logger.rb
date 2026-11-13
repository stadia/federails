require 'logger'

module Fedipub
  # Generic logger interface
  #
  # @return [::Logger] an object that acts like [::Logger](https://ruby.github.io/logger/)
  # @example
  #   Fedipub.logger.warn "Look out!"
  def self.logger
    Logger.instance.logger
  end

  # Set logger object for Fedipub log messages.
  #
  # Defaults to simple logging to `$stdout`
  #
  # @param val [::Logger] The logger to use; must be API-compatible with Ruby's built-in [Logger](https://ruby.github.io/logger/)
  # @example
  #   Fedipub.logger = Rails.logger
  def self.logger=(val)
    Logger.instance.logger = val
  end

  # Generic logger interface.
  #
  # Singleton object; no need to call this directly, use via {Fedipub.logger Fedipub.logger} instead.
  #
  # @example
  #   Fedipub.logger = Rails.logger
  #
  #   Fedipub.logger.warn "Look out!"
  class Logger
    include Singleton

    # The actual logger object; expected to be API-compatible with Ruby's built-in [Logger](https://ruby.github.io/logger/)
    attr_accessor :logger

    def initialize
      @logger = ::Logger.new($stdout)
    end
  end
end
