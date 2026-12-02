# typed: true
# rbs_inline: enabled

module Fedipub
  module Utils
    class Context
      # @rbs @urls: Array[String]
      # @rbs @object: Hash[Symbol | String, untyped]

      def initialize
        @urls = ['https://www.w3.org/ns/activitystreams']
        @object = {}
      end

      def merge!(additions)
        [additions].flatten.each do |item|
          next if item.nil?

          if item.is_a? String
            @urls << item
          elsif item.is_a? Hash
            @object.deep_merge!(item)
          else
            raise "Unsupported context data #{item.inspect}"
          end
        end
        self
      end

      def to_jbuilder(jbuilder)
        jbuilder.set! :@context, data
      end

      def data
        ctx = [
          *@urls.uniq,
          @object,
        ].compact_blank
        ctx.length == 1 ? ctx.first : ctx
      end
    end
  end
end
