require 'logger'

module Fedipub
  def self.logger
    Logger.instance.logger
  end

  def self.logger=(val)
    Logger.instance.logger = val
  end

  class Logger
    include Singleton

    attr_accessor :logger

    def initialize
      @logger = ::Logger.new($stdout)
    end
  end
end
