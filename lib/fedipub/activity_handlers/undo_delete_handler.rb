# Processes incoming Undo activities for Delete activities
module Fedipub
  module ActivityHandlers
    class UndoDeleteHandler
      def self.perform(activity)
        # Get to original object
        delete_activity = Fediverse::Request.dereference(activity['object'])
        object = Fedipub::Utils::Object.find_distant_object_in_all(delete_activity['object'])
        return if object.blank?

        object.run_callbacks :on_fedipub_undelete_requested
      end
    end
  end
end
