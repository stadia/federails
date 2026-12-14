# rbs_inline: enabled

module Fedipub
  # A block between two actors.
  #
  # Local actors block others with Actor#block!. Block activities received from distant actors are stored too
  # (see Fedipub::ActivityHandlers::BlockHandler), so the blocking actor isn't always local.
  class Block < ApplicationRecord
    belongs_to :actor, class_name: 'Fedipub::Actor'
    belongs_to :blocked_actor, class_name: 'Fedipub::Actor'

    validates :blocked_actor_id, uniqueness: { scope: :actor_id }
  end
end
