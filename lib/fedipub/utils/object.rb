# typed: true
# rbs_inline: enabled

module Fedipub
  module Utils
    # Methods to manipulate incoming objects
    class Object
      class << self
        # Finds data from an object or its ID.
        #
        # When data exists locally, the entity is returned.
        # For distant data, a new instance is returned unless the target does not exist.
        #
        # @param object_or_id [String, Hash] String identifier or incoming object
        #
        # @return [ApplicationRecord, nil] Entity or nil when invalid/not found
        def find_or_initialize(object_or_id)
          federated_url = object_or_id.is_a?(Hash) ? object_or_id['id'] : object_or_id

          route = local_route(federated_url)
          return from_local_route(route) if route

          from_distant_server(object_or_id)
        end

        # Finds an already stored entity from an object or its ID, without dereferencing distant objects.
        #
        # Unlike .find_or_initialize, this never fetches remote data nor returns unsaved instances.
        # Hash objects matching a configured data type are looked up in that type first; every lookup
        # also searches actors, followings and all data entities, so an entity stored under another
        # class than the current type handler is still found.
        #
        # @param object_or_id [String, Hash] String identifier or incoming object
        #
        # @return [ActiveRecord::Base, nil] Stored data entity, Fedipub::Actor or Fedipub::Following; nil when not
        #   found locally
        def find_existing(object_or_id)
          federated_url = object_or_id.is_a?(Hash) ? object_or_id['id'] : object_or_id
          return if federated_url.blank?

          route = local_route(federated_url)
          return from_local_route(route) if route

          handler = Fedipub.data_entity_handler_for(object_or_id) if object_or_id.is_a?(Hash)
          return handler[:class].find_by(federated_url: federated_url) || find_distant_object_in_all(federated_url) if handler

          find_distant_object_in_all(federated_url)
        end

        # Search for a distant object in actors and configured data entities.
        #
        # This is useful to find something when the type is unknown, as an object from a Delete activity.
        #
        # @param federated_url [String] Object identifier
        # @return [Fedipub::Actor, Fedipub::DataEntity, Fedipub::Following, nil]
        def find_distant_object_in_all(federated_url)
          # Search in actors
          actor = Fedipub::Actor.find_by federated_url: federated_url
          return actor if actor.present?

          # Search in followings
          following = Fedipub::Following.find_by federated_url: federated_url
          return following if following.present?

          # Search in data entities
          entity = nil #: ActiveRecord::Base?
          Fedipub.configuration.data_types.keys.sort.each do |klass|
            entity = klass.constantize.find_by federated_url: federated_url

            break if entity.present?
          end

          entity
        end

        # Finds or initializes an entity from an ActivityPub object or id
        #
        # @see .find_or_initialize
        #
        # @param object_or_id [String, Hash] String identifier or incoming object
        #
        # @return [ApplicationRecord, nil] Entity or nil when invalid/not found
        def find_or_initialize!(object_or_id)
          entity = find_or_initialize object_or_id
          raise ActiveRecord::RecordNotFound unless entity

          entity
        end

        # Finds or create an entity from an ActivityPub object or id
        #
        # Note that the data transformer MUST return timestamps from the ActivityPub object if used on the model,
        # as they won't be set automatically.
        #
        # @see .find_or_initialize!
        #
        # @param object_or_id [String, Hash] String identifier or incoming object
        #
        # @return [ApplicationRecord, nil] Entity or nil when invalid/not found
        def find_or_create!(object_or_id)
          entity = find_or_initialize! object_or_id
          return entity if entity.persisted?

          begin
            entity.save!(touch: false)
          rescue ActiveRecord::RecordNotUnique
            existing_entity = entity.class.find_by federated_url: entity[:federated_url]
            raise unless existing_entity

            return existing_entity
          end

          entity
        end

        # Returns the timestamps to use from an ActivityPub object
        #
        # @param hash [Hash] ActivityPub object
        #
        # @return [Hash] Hash with timestamps
        def timestamp_attributes(hash)
          {
            created_at: hash['published'] ||= Time.current,
            updated_at: hash['updated'].presence || hash['published'],
          }
        end

        private

        #: (String) -> Hash[Symbol, String]?
        def local_route(url)
          route = Utils::Host.local_route(url)

          return nil unless route && route[:controller] == 'fedipub/rails/server/published' && route[:action] == 'show'

          route
        end

        #: (Hash[Symbol, String]) -> ActiveRecord::Base?
        def from_local_route(route)
          config = Fedipub.data_entity_handled_on(route[:publishable_type]) || fallback_local_config(route[:publishable_type])
          return unless config

          config[:class]&.find_by(config[:url_param] => route[:id])
        rescue ActiveRecord::RecordNotFound
          nil
        end

        def fallback_local_config(route_path_segment)
          klass_name = route_path_segment.to_s.singularize.classify
          klass = klass_name.safe_constantize
          return unless klass
          return unless klass.respond_to?(:find_by)

          { class: klass, url_param: :id }
        end

        #: (String | Hash[String, untyped]) -> ActiveRecord::Base?
        def from_distant_server(federated_url)
          hash = Fediverse::Request.dereference(federated_url)
          return unless hash

          handler = Fedipub.data_entity_handler_for hash
          return unless handler

          entity = handler[:class].find_by federated_url: hash['id']
          return entity if entity

          entity = handler[:class].new_from_activitypub_object(hash)
          return unless entity

          entity.fedipub_actor = Fedipub::Actor.find_by_federation_url attributed_to_url(hash['attributedTo']) unless entity.fedipub_actor

          entity
        end

        # `attributedTo` may be a String, a linked object with an `id`, or an
        # Array of either — all valid per ActivityStreams. find_by_federation_url
        # expects a String, so normalize to the first URL. Passing the raw Array
        # would raise `NoMethodError: undefined method 'match?' for an Array`.
        #: (Object) -> String?
        def attributed_to_url(attributed_to)
          Array.wrap(attributed_to).filter_map do |value|
            value.is_a?(Hash) ? value['id'] : value
          end.first
        end
      end
    end
  end
end
