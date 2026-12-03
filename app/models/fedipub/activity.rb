module Fedipub
  # Activities can be compared to a log of what happened in the Fediverse.
  #
  # Activities from local actors ends in the actors _outboxes_.
  # Activities form distant actors comes from the actor's _inbox_.
  # We try to only keep activities _from_ local actors, and external activities _targetting_ local actors.
  #
  # See also:
  #   - https://www.w3.org/TR/activitypub/#outbox
  #   - https://www.w3.org/TR/activitypub/#inbox
  class Activity < ApplicationRecord
    include Fedipub::HasUuid
    include Fedipub::Concerns::QuoteRequest

    belongs_to :entity, polymorphic: true
    belongs_to :actor

    scope :feed_for, lambda { |actor|
      actor_ids = []
      Following.accepted.where(actor: actor).find_each do |following|
        actor_ids << following.target_actor_id
      end
      # Filter out blocked or blocking actors
      (Block.where(actor: actor).pluck(:blocked_actor_id) + Block.where(blocked_actor: actor).pluck(:actor_id)).each do |id|
        actor_ids.delete(id)
      end
      where(actor_id: actor_ids)
    }

    # Activities received from distant actors are only stored: we can't sign them, and they are not ours to deliver
    after_create_commit :post_to_inboxes, if: -> { actor.local? }

    before_validation :set_default_addressing, on: :create
    validate :check_if_blocked

    serialize :cc, coder: YAML
    serialize :to, coder: YAML
    serialize :result, coder: YAML
    serialize :instrument, coder: YAML

    # Sends an Undo activity to reverse this one.
    #
    # Used for unfollowing, unliking, unboosting, etc.
    #
    # @return [Fedipub::Activity] the new Undo activity
    def undo!
      Activity.create! actor: actor, action: 'Undo', entity: self, to: to, cc: cc
    end

    private

    def check_if_blocked
      errors.add(:entity, 'is invalid') if entity.try(:blocks?, actor) ||
                                           entity.try(:fedipub_actor)&.blocks?(actor)
    end

    # Sets up default public-and-followers addressing unless to and cc are already set
    #
    # This retains compatibility with previous behaviour
    def set_default_addressing
      return if to.present? || cc.present?

      self.to = [Fediverse::Collection::PUBLIC]
      self.cc = [
        actor.followers_url,
        (entity.try(:followers_url) if entity.try(:local?)),
      ].compact.uniq
    end

    def post_to_inboxes
      NotifyInboxJob.perform_later(self)
    end
  end
end
