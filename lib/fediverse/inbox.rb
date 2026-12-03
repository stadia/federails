require 'fediverse/request'

require 'fedipub/activity_handlers/accept_follow_handler'
require 'fedipub/activity_handlers/block_handler'
require 'fedipub/activity_handlers/delete_handler'
require 'fedipub/activity_handlers/follow_handler'
require 'fedipub/activity_handlers/quote_request_handler'
require 'fedipub/activity_handlers/undo_delete_handler'
require 'fedipub/activity_handlers/undo_follow_handler'

module Fediverse
  class Inbox
    @@handlers = {} # rubocop:todo Style/ClassVars
    class << self
      # Registers a handler for incoming data
      #
      # Unless a specific type is not implemented in Fedipub, you should leave the 'Delete' activity to Fedipub:
      # it will dispatch a `on_fedipub_delete_requested` event on the right objects.
      #
      # @param activity_type [String] Target activity type ('Create', 'Follow', 'Like', ...)
      #   See https://www.w3.org/TR/activitystreams-vocabulary/#activity-types for a list of common ones
      # @param object_type [String] Type of the related object ('Article', 'Note', ...)
      #   See https://www.w3.org/TR/activitystreams-vocabulary/#object-types for a list of common object types
      # @param klass [String] Class handling the incoming object
      # @param method [Symbol] Method in the class that will handle the object
      def register_handler(activity_type, object_type, klass, method)
        @@handlers[activity_type] ||= {}
        @@handlers[activity_type][object_type] ||= {}
        @@handlers[activity_type][object_type][klass] = method
      end

      # Executes the registered handler for an incoming object
      #
      # @param payload [Hash] Dereferenced activity
      # @param actor_id [String] The ID of the actor found from the inbox path. If nil, message was delivered to shared inbox. Not currently used.
      def dispatch_request(payload, actor_id: nil) # rubocop:disable Lint/UnusedMethodArgument
        return dispatch_delete_request(payload) if payload['type'] == 'Delete'

        payload['object'] = Fediverse::Request.dereference(payload['object']) if payload.key? 'object'

        handlers = get_handlers(payload['type'], payload.dig('object', 'type'))
        handlers.each_pair do |klass, method|
          klass.send method, payload
        end
        return true unless handlers.empty?

        Fedipub.logger.debug { "Unhandled activity type: #{payload['type']}" }
        false
      end

      private

      def dispatch_delete_request(payload)
        payload['object'] = payload['object']['id'] unless payload['object'].is_a? String
        object = Fedipub::Utils::Object.find_distant_object_in_all payload['object']
        return if object.blank?

        object.run_callbacks :on_fedipub_delete_requested
      end

      def get_handlers(activity_type, object_type)
        {}.merge(@@handlers.dig(activity_type, object_type) || {})
          .merge(@@handlers.dig(activity_type, '*') || {})
          .merge(@@handlers.dig('*', '*') || {})
          .merge(@@handlers.dig('*', object_type) || {})
      end
    end

    register_handler 'Follow', '*', Fedipub::ActivityHandlers::FollowHandler, :perform
    register_handler 'Accept', 'Follow', Fedipub::ActivityHandlers::AcceptFollowHandler, :perform
    register_handler 'Undo', 'Follow', Fedipub::ActivityHandlers::UndoFollowHandler, :perform
    register_handler 'Delete', '*', Fedipub::ActivityHandlers::DeleteHandler, :perform
    register_handler 'Undo', 'Delete', Fedipub::ActivityHandlers::UndoDeleteHandler, :perform
    register_handler 'QuoteRequest', '*', Fedipub::ActivityHandlers::QuoteRequestHandler, :perform
  end
end
