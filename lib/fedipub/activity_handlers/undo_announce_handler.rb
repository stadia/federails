# typed: true
# rbs_inline: enabled

require 'fediverse/request'
require 'fedipub/activity_handlers/entity_callback'

# Processes incoming Undo activities for Announce activities
module Fedipub
  module ActivityHandlers
    class UndoAnnounceHandler
      def self.perform(activity)
        original_activity = Fediverse::Request.dereference(activity['object'])
        return false unless original_activity && activity['actor'] == original_activity['actor']

        entity = EntityCallback.resolve_target_entity(original_activity&.dig('object'))
        return true unless entity

        EntityCallback.run(entity, :on_fedipub_undo_announce_received, activity['actor'])
      end
    end
  end
end
