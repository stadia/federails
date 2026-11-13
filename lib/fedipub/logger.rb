require 'logger'

module Fedipub
  def self.logger
    Logger.instance.logger
  end

  class Logger
    include Singleton

    attr_accessor :logger

    def initialize
      @logger = ::Rails.logger
    end
  end
end
