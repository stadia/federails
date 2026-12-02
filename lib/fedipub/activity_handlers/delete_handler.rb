# typed: true
# rbs_inline: enabled

# Processes incoming Delete activities
module Fedipub
  module ActivityHandlers
    class DeleteHandler
      # Also called by Fediverse::Inbox.dispatch_request before dereferencing, as the object may already be gone.
      #: (Hash[String, untyped]) -> Object?
      def self.perform(activity)
        object_ref = activity['object'].is_a?(Hash) ? activity['object']['id'] : activity['object']
        object = Fedipub::Utils::Object.find_distant_object_in_all(object_ref)
        return if object.blank?

        object.run_callbacks :on_fedipub_delete_requested
      end
    end
  end
end
