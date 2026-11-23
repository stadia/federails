require 'fediverse/signature'

module Fediverse
  class Notifier
    class << self
      # Posts an activity to its recipients
      #
      # @param activity [Fedipub::Activity]
      def post_to_inboxes(activity)
        # Get the list of actors we need to send the activity to
        inboxes = inboxes_for(activity)
        Fedipub.logger.debug('Nobody to notice') && return if inboxes.none?

        # Deliver to each inbox
        message = payload(activity)
        inboxes.each do |url|
          Fedipub.logger.debug { "Sending activity ##{activity.id} to inbox at #{url}" }
          post_to_inbox(inbox_url: url, message: message, from: activity.actor)
        end
      end

      private

      # Overridden by Fedipub::Moderation for filtering
      def post_to_inbox(inbox_url:, message:, from: nil)
        Fedipub::Utils::JsonRequest.post(url: inbox_url, message: message, from: from)
      end

      # Determines the list of inboxes that the activity should be delivered to
      #
      # @return [Array<Fedipub::Actor>]
      def inboxes_for(activity)
        return [] unless activity.actor.local?

        [activity.to, activity.cc].flatten.compact.reject { |x| x == Fediverse::Collection::PUBLIC }.map do |url|
          actor = Fedipub::Actor.find_or_create_by_federation_url(url)
          actor.preferred_inbox_url
        rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid
          collection_to_actors(url).map(&:preferred_inbox_url)
        end.flatten.compact.uniq
      end

      def collection_to_actors(url)
        collection = Collection.fetch(url)
        collection.filter_map do |actor_url|
          Fedipub::Actor.find_or_create_by_federation_url(actor_url)
        rescue ActiveRecord::RecordNotFound, ActiveRecord::RecordInvalid
          nil
        end
      rescue Fedipub::Errors::NotACollection, Fedipub::Errors::UnhandledResponseStatus
        []
      end

      def payload(activity)
        Fedipub::Rails::ServerController.renderer.new.render(
          template: 'fedipub/rails/server/activities/show',
          assigns:  { activity: activity },
          format:   :json
        )
      end
    end
  end
end
