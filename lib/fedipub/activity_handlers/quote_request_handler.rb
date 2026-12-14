# Processes incoming QuoteRequest activities
#
# We automatically create persisted activities for these, because approval is
# needed and that might be immediate, or might be interactive later on.
#
# See https://w3id.org/fep/044f for protocol details
module Fedipub
  module ActivityHandlers
    class QuoteRequestHandler
      def self.perform(activity)
        # Inbox payloads are parsed JSON with string keys
        activity_hash = Fediverse::Request.dereference(activity).deep_stringify_keys

        # Get the objects and actors involved
        quoting_actor = Fedipub::Actor.find_or_create_by_object activity_hash['actor']
        object = Fedipub::Utils::Object.find_or_initialize(activity_hash['object'])
        return unless object&.persisted? && quoting_actor&.persisted? && object.try(:local_fedipub_entity?) && object.federated_url.present?
        return if object.fedipub_actor&.blocks?(quoting_actor)

        # An incoming request is stored for approval, not sent as a local activity.
        Fedipub::Activity.transaction do
          request = Fedipub::Activity.create!(
            action:        'QuoteRequest',
            actor:         quoting_actor,
            entity:        object,
            federated_url: activity_hash['id'],
            to:            activity_hash['to'],
            cc:            activity_hash['cc'],
            instrument:    activity_hash['instrument']
          )
          object.try(:on_new_quote_request, request)
          request
        end
      end
    end
  end
end
