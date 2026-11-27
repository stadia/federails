module Fedipub
  class Block < ApplicationRecord
    belongs_to :actor, class_name: "Fedipub::Actor"
    belongs_to :blocked_actor, class_name: "Fedipub::Actor", optional: true

    validates :actor, presence: true
    validate :actor_must_be_local, if: -> { actor.present? }

    private

    def actor_must_be_local
      errors.add(:actor, 'must be local') unless actor.local?
    end
  end
end
