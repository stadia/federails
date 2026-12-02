# rbs_inline: enabled

module Fedipub
  module Server
    class PublishableResource < BaseResource
      attribute :@context do |publishable|
        next unless params.fetch(:context, true)

        additional = [interaction_policy(publishable)&.delete(:@context), publishable_data(publishable).delete(:@context)]
        Fedipub::SerializerSupport.json_ld_context(additional: additional)
      end

      attribute :id, &:federated_url
      attribute :actor do |publishable|
        publishable.fedipub_actor.federated_url
      end
      attribute :to do
        [Fediverse::Collection::PUBLIC]
      end
      attribute :cc do |publishable|
        [publishable.fedipub_actor.followers_url]
      end

      attribute :interactionPolicy do |publishable|
        interaction_policy(publishable)&.tap { |policy| policy.delete(:@context) }
      end

      # publishable_data is symbolized by normalize_activitypub_hash while Alba
      # attributes come back string-keyed; merging the two as-is would keep both
      # variants and emit duplicate JSON keys (e.g. "@context" twice). Strict
      # JSON-LD consumers (Fedify/Hollo, ...) choke on that, so normalize the
      # Alba side before merging.
      def serializable_hash
        publishable_data(object).merge(super.deep_symbolize_keys)
      end

      def interaction_policy(publishable)
        policy = publishable.try(:interaction_policy)
        normalize_activitypub_hash(policy) if policy
      end

      def publishable_data(publishable)
        normalize_activitypub_hash(publishable.to_activitypub_object || {})
      end
    end
  end
end
