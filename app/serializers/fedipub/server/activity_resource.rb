# rbs_inline: enabled

module Fedipub
  module Server
    class ActivityResource < BaseResource
      URI_ONLY_OBJECT_ACTIONS = %w[Follow Like Announce].freeze

      attribute :@context do |_activity|
        Fedipub::SerializerSupport.json_ld_context if include_context?
      end

      # A distant activity (e.g. a received Follow or QuoteRequest nested in an Accept) keeps its own id
      attribute :id do |activity|
        remote_id = activity.try(:federated_url)
        next remote_id if remote_id.present? && !activity.actor.local?

        Fedipub::SerializerSupport.route_helpers.server_actor_activity_url(activity.actor, activity)
      end

      attribute :type, &:action
      attribute :actor do |activity|
        activity.actor.federated_url
      end

      attribute :to do |activity|
        activity.to if include_addressing?
      end

      attribute :cc do |activity|
        activity.cc if include_addressing?
      end

      attribute :audience do |activity|
        activity.try(:audience) if include_addressing?
      end

      attribute :result, &:result
      attribute :instrument, &:instrument

      attribute :object do |activity|
        serialize_object(activity.entity, action: activity.action)
      end

      def include_context?
        params.fetch(:context, true)
      end

      def include_addressing?
        params.fetch(:addressing, true)
      end

      def serialize_object(entity, action: nil)
        # For Follow, Like, Announce, etc. return only the object's URI
        return entity.federated_url if action.in?(URI_ONLY_OBJECT_ACTIONS) && entity.respond_to?(:federated_url)

        case entity
        when Fedipub::Activity
          self.class.new(entity, params: { context: false, addressing: false }).serializable_hash
        when Fedipub::Actor
          Fedipub::Server::ActorResource.new(entity).serializable_hash.except(:@context)
        else
          return activitypub_object(entity) if entity.respond_to?(:to_activitypub_object)
          return entity.federated_url if entity.respond_to?(:federated_url)

          nil
        end
      end

      # Same object as PublishableResource renders, so delivered posts carry their interactionPolicy too
      def activitypub_object(entity)
        return entity.to_activitypub_object unless entity.respond_to?(:interaction_policy)

        data = Fedipub::Server::PublishableResource.new(entity).publishable_data(entity)
        contexts = data.delete(:@context).flatten.compact
        contexts.empty? ? data : data.merge('@context': contexts)
      end
    end
  end
end
