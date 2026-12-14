# typed: true
# rbs_inline: enabled

require 'fediverse/request'

require 'fedipub/activity_handlers/accept_follow_handler'
require 'fedipub/activity_handlers/announce_handler'
require 'fedipub/activity_handlers/block_handler'
require 'fedipub/activity_handlers/delete_handler'
require 'fedipub/activity_handlers/follow_handler'
require 'fedipub/activity_handlers/like_handler'
require 'fedipub/activity_handlers/quote_request_handler'
require 'fedipub/activity_handlers/reject_follow_handler'
require 'fedipub/activity_handlers/undo_announce_handler'
require 'fedipub/activity_handlers/undo_block_handler'
require 'fedipub/activity_handlers/undo_delete_handler'
require 'fedipub/activity_handlers/undo_follow_handler'
require 'fedipub/activity_handlers/undo_like_handler'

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

      # Dispatches an incoming ActivityPub activity to the appropriate handler.
      #
      # Performs de-duplication (AP Section 5.2), origin verification for Update
      # activities (AP Section 7.3), and records processed activity IDs for
      # future de-duplication.
      #
      # @param payload [Hash] Raw activity JSON from the inbox POST
      # @return [true] when the activity was successfully handled
      # @return [:duplicate] when the activity has already been processed
      # @return [false] when no handler matched, verification failed or the sender is blocked
      # @param actor_id [String, nil] Actor route parameter, absent for shared inbox delivery
      def dispatch_request(payload, actor_id: nil) # rubocop:disable Metrics/CyclomaticComplexity, Metrics/PerceivedComplexity
        return :duplicate if payload['id'].present? && Fedipub::Activity.exists?(federated_url: payload['id'])

        dispatched_at = Time.current

        if payload['type'] == 'Delete'
          result = Fedipub::ActivityHandlers::DeleteHandler.perform(payload)
          record_processed_activity(payload, dispatched_at) if result
          return result
        end

        # Drop messages from blocked actors
        return false if blocked?(payload, actor_id)

        if payload.key?('object')
          original_object = payload['object']
          payload['object'] = Fediverse::Request.dereference(original_object) || original_object
        end

        object_id = payload['object'].is_a?(Hash) ? payload['object']['id'] : payload['object']
        if (payload['type'] == 'Update') && !(payload['actor'].present? && object_id.present? && same_origin?(payload['actor'], object_id))
          Fedipub.logger.warn do
            "Rejected Update: origin verification failed (actor: #{payload['actor']}, object: #{object_id})"
          end
          return false
        end

        object_type = payload['object'].is_a?(Hash) ? payload['object']['type'] : nil
        handlers = get_handlers(payload['type'], object_type)
        handlers.each_pair do |klass, method|
          klass.send method, payload
        end

        if handlers.empty?
          Fedipub.logger.debug { "Unhandled activity type: #{payload['type']}" }
          return false
        end

        record_processed_activity(payload, dispatched_at)
        true
      end

      # Checks whether an incoming activity should be forwarded to local followers.
      # AP Section 7.1.2: forward when all conditions are met:
      # 1. Activity has not been seen before (handled by dispatch_request de-duplication)
      # 2. to/cc/audience addresses a collection owned by this server
      # 3. inReplyTo/object/target/tag references an object owned by this server
      #
      # @param payload [Hash] The activity payload that was just dispatched
      def maybe_forward(payload)
        return unless references_local_object?(payload)

        collection_urls = addressed_local_collections(payload)
        return if collection_urls.empty?

        Fediverse::Notifier.forward_activity(payload, collection_urls, exclude_actor: payload['actor'])
      end

      private

      # Inbox paths carry the receiving actor's uuid; shared inbox deliveries have none
      #: (Hash[String, untyped], String?) -> bool
      def blocked?(payload, actor_id)
        return false unless actor_id
        # A blocked actor can still lift its own block of the receiving actor
        return false if payload['type'] == 'Undo' && payload['object'].is_a?(Hash) && payload['object']['type'] == 'Block'

        sending_actor = Fedipub::Actor.find_or_create_by_object payload['actor']
        Fedipub::Actor.find_by(uuid: actor_id)&.blocks?(sending_actor) || false
      end

      # Best-effort recording of processed activity for de-duplication.
      # Uses actor as fallback entity when the object is not already stored locally.
      # Failures here must not propagate since the activity was already handled successfully.
      #: (Hash[String, untyped], ActiveSupport::TimeWithZone) -> void
      def record_processed_activity(payload, dispatched_at)
        federated_url = payload['id']
        return if federated_url.blank?

        actor = Fedipub::Actor.find_or_create_by_object(payload['actor'])

        existing_activity = Fedipub::Activity.find_by(federated_url: federated_url)
        return update_processed_activity!(existing_activity, payload) if existing_activity

        recent_activity = Fedipub::Activity.where(actor: actor, action: payload['type'], federated_url: nil)
                                           .where(created_at: dispatched_at..)
                                           .order(created_at: :asc) # oldest = most likely ours
                                           .first

        return recent_activity.update!(federated_url: federated_url) if recent_activity

        entity = entity_for_processed_activity(payload, actor)
        return unless entity

        Fedipub::Activity.create!(
          actor:         actor,
          action:        payload['type'],
          entity:        entity,
          federated_url: federated_url,
          to:            payload['to'],
          cc:            payload['cc'],
          bto:           payload['bto'],
          bcc:           payload['bcc'],
          audience:      payload['audience']
        )
      rescue StandardError => e
        Fedipub.logger.warn { "Failed to record processed activity #{federated_url}: #{e.message}" }
      end

      # Returns merged handlers matching the given activity and object types,
      # including wildcard ('*') registrations.
      def get_handlers(activity_type, object_type)
        {}.merge(@@handlers.dig(activity_type, object_type) || {})
          .merge(@@handlers.dig(activity_type, '*') || {})
          .merge(@@handlers.dig('*', '*') || {})
          .merge(@@handlers.dig('*', object_type) || {})
      end

      # Compares host and port of two URLs for same-origin verification (AP Section 7.3).
      #: (String?, String?) -> bool
      def same_origin?(actor_url, object_url)
        return false if actor_url.blank? || object_url.blank?

        actor_uri = URI.parse(actor_url)
        object_uri = URI.parse(object_url)
        actor_uri.host == object_uri.host && actor_uri.port == object_uri.port
      rescue URI::InvalidURIError
        false
      end

      # Returns true if to/cc/audience addresses a collection owned by this server.
      #: (Hash[String, untyped]) -> bool
      def references_local_collection?(payload)
        addressed_local_collections(payload).any?
      end

      # Returns true if inReplyTo, object, target, or tag references an object owned by this server.
      #: (Hash[String, untyped]) -> bool
      def references_local_object?(payload)
        object = payload['object'].is_a?(Hash) ? payload['object'] : {}
        refs = [
          object['inReplyTo'],
          object['id'],
          payload['target'],
          payload['object'].is_a?(String) ? payload['object'] : nil,
          object.fetch('tag', []).map { |tag| tag.is_a?(Hash) ? tag['href'] || tag['id'] : tag },
        ].flatten.compact

        refs.any? { |url| local_object_reference?(url) }
      end

      # Extracts local collection URLs from to/cc/audience addressing fields.
      #: (Hash[String, untyped]) -> Array[String]
      def addressed_local_collections(payload)
        [payload['to'], payload['cc'], payload['audience']].flatten.compact.select { |url| local_collection_url?(url) }
      end

      # Checks if a URL resolves to a local followers collection via route recognition.
      # AP Section 7.1.2: forwarding targets followers collections only, not following.
      #: (String) -> bool
      def local_collection_url?(url)
        route = Fedipub::Utils::Host.local_route(url)
        route.present? && route[:controller] == 'fedipub/rails/server/actors' && route[:action] == 'followers'
      rescue URI::InvalidURIError, ActionController::RoutingError
        false
      end

      # Checks if a URL resolves to any local Fedipub resource via route recognition.
      #: (String) -> bool
      def local_object_reference?(url)
        route = Fedipub::Utils::Host.local_route(url)
        return false if route.blank?

        %w[fedipub/rails/server/actors fedipub/rails/server/followings fedipub/rails/server/activities fedipub/rails/server/published].include?(route[:controller])
      rescue URI::InvalidURIError, ActionController::RoutingError
        false
      end

      # Resolves the entity (polymorphic object) for a processed activity record.
      # Only already stored entities are used: the record is a processing log and must not
      # fetch or persist distant objects (e.g. a boosted distant Note). Falls back to actor otherwise.
      #: (Hash[String, untyped], Fedipub::Actor) -> ActiveRecord::Base?
      def entity_for_processed_activity(payload, actor)
        object = payload['object']
        return actor if payload['type'] == 'Delete' && object == actor.federated_url
        return actor if object.is_a?(Hash) && object['id'] == actor.federated_url
        return actor if object.nil?

        if object.is_a?(String) || (object.is_a?(Hash) && object['id'].present?)
          Fedipub::Utils::Object.find_existing(object) || actor
        else
          actor
        end
      end

      #: (Fedipub::Activity, Hash[String, untyped]) -> void
      def update_processed_activity!(activity, payload)
        addressing_fields = %w[to cc bto bcc audience]
        updates = addressing_fields.each_with_object({}) do |field, hash|
          hash[field.to_sym] = payload[field] if payload.key?(field)
        end
        activity.update!(updates) if updates.any?
      end
    end

    register_handler 'Follow', '*', Fedipub::ActivityHandlers::FollowHandler, :perform
    register_handler 'Accept', 'Follow', Fedipub::ActivityHandlers::AcceptFollowHandler, :perform
    register_handler 'Reject', 'Follow', Fedipub::ActivityHandlers::RejectFollowHandler, :perform
    register_handler 'Undo', 'Follow', Fedipub::ActivityHandlers::UndoFollowHandler, :perform
    register_handler 'Delete', '*', Fedipub::ActivityHandlers::DeleteHandler, :perform
    register_handler 'Undo', 'Delete', Fedipub::ActivityHandlers::UndoDeleteHandler, :perform
    register_handler 'Like', '*', Fedipub::ActivityHandlers::LikeHandler, :perform
    register_handler 'Undo', 'Like', Fedipub::ActivityHandlers::UndoLikeHandler, :perform
    register_handler 'Announce', '*', Fedipub::ActivityHandlers::AnnounceHandler, :perform
    register_handler 'Undo', 'Announce', Fedipub::ActivityHandlers::UndoAnnounceHandler, :perform
    register_handler 'Block', '*', Fedipub::ActivityHandlers::BlockHandler, :perform
    register_handler 'Undo', 'Block', Fedipub::ActivityHandlers::UndoBlockHandler, :perform
    register_handler 'QuoteRequest', '*', Fedipub::ActivityHandlers::QuoteRequestHandler, :perform
  end
end
