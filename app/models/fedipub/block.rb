module Fedipub
  class Block < ApplicationRecord
    belongs_to :actor, class_name: "Fedipub::Actor"
    belongs_to :blocked_actor, class_name: "Fedipub::Actor", optional: true

    validates :actor, presence: true
  end
end
