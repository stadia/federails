require 'active_support'
require 'active_support/concern'

module Fedipub
  module Concerns
    module Blocker
      extend ActiveSupport::Concern

      # Blocks another actor.
      #
      # @param actor [Fedipub::Actor or String] the actor to be blocked, either as an object or as the actor's activitypub `id`
      #
      # @return [Fedipub::Block] a newly-created Block object
      def block!(actor)
        blocked_actor = actor.is_a?(String) ? actor_from_reference(actor) : actor
        raise ArgumentError unless blocked_actor.is_a? Actor

        transaction do
          # Stops delivering to the blocked actor as a follower; Following callbacks send an Undo for our own follow
          Following.where(actor: self, target_actor: blocked_actor)
                   .or(Following.where(actor: blocked_actor, target_actor: self))
                   .destroy_all
          Block.create!(actor: self, blocked_actor: blocked_actor)
        end
      end

      # Does this actor block another?
      def blocks?(blocked)
        Block.where(actor: self, blocked_actor: blocked).any?
      end

      # Is this actor blocked by another?
      def blocked_by?(actor)
        Block.where(actor: actor, blocked_actor: self).any?
      end

      private

      def actor_from_reference(reference)
        if reference.starts_with?('acct:') || reference.starts_with?('@')
          Actor.find_or_create_by_account(reference)
        else
          Actor.find_or_create_by_federation_url(reference)
        end
      end
    end
  end
end
