# Processes incoming Delete activities
module Fedipub
  module ActivityHandlers
    class DeleteHandler
      def self.perform(activity)
        object = Fedipub::Utils::Object.find_distant_object_in_all(activity['object'])
        return if object.blank?

        object.run_callbacks :on_fedipub_delete_requested
      end
    end
  end
end
