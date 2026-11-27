module Fedipub
  class Block < ApplicationRecord
    belongs_to :actor, class_name: 'Fedipub::Actor'
    belongs_to :blocked_actor, class_name: 'Fedipub::Actor'

    validate :actor_must_be_local, if: -> { actor.present? } # It always will be, but there's no point raising more errors if the actor isn't set

    private

    def actor_must_be_local
      errors.add(:actor, 'must be local') unless actor.local?
    end
  end
end
