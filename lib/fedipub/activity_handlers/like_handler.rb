# typed: true
# rbs_inline: enabled

require 'fedipub/activity_handlers/entity_callback'

# Processes incoming Like activities
module Fedipub
  module ActivityHandlers
    class LikeHandler
      def self.perform(activity)
        entity = EntityCallback.resolve_target_entity(activity['object'])
        return true unless entity

        EntityCallback.run(entity, :on_fedipub_like_received, activity['actor'])
      end
    end
  end
end
