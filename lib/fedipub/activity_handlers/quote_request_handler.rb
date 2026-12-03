# Processes incoming QuoteRequest activities
#
# We automatically create persisted activities for these, because approval is
# needed and that might be immediate, or might be interactive later on.
#
# See https://w3id.org/fep/044f for protocol details
module Fedipub
  module ActivityHandlers
    class QuoteRequestHandler
      def self.perform(activity) # rubocop:disable Metrics/MethodLength, Metrics/AbcSize
        # Payloads received in inboxes are parsed JSON, with string keys
        activity_hash = Fediverse::Request.dereference(activity).deep_stringify_keys

        # Get the objects and actors involved
        quoting_actor = Fedipub::Actor.find_or_create_by_object activity_hash['actor']
        object = Fedipub::Utils::Object.find_or_initialize(activity_hash['object'])
        return unless object&.persisted? && quoting_actor&.persisted?

        # Store the activity
        activity = object.send(:create_fedipub_activity,
                               'QuoteRequest',
                               actor:         quoting_actor,
                               federated_url: activity_hash['id'],
                               to:            activity_hash['to'],
                               cc:            activity_hash['cc'],
                               instrument:    activity_hash['instrument'])

        # Inform the object that there's a new quote request
        object.try(:on_new_quote_request, activity) if activity&.persisted?

        activity
      end
    end
  end
end
