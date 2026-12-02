# typed: true
# rbs_inline: enabled

# Processes incoming Undo activities for Delete activities
module Fedipub
  module ActivityHandlers
    class UndoDeleteHandler
      #: (Hash[String, untyped]) -> void
      def self.perform(activity)
        # Get to original object
        delete_activity = Fediverse::Request.dereference(activity['object'])
        return if delete_activity.blank?

        object = Fedipub::Utils::Object.find_distant_object_in_all(delete_activity['object'])
        return if object.blank?

        object.run_callbacks :on_fedipub_undelete_requested
      end
    end
  end
end
