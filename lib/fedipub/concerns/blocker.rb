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
        blocked_actor = actor
        if actor.is_a?(String)
          blocked_actor = if actor.starts_with?('acct:') || actor.starts_with?('@')
                            Actor.find_or_create_by_account(actor)
                          else
                            Actor.find_or_create_by_federation_url(actor)
                          end
        end
        raise ArgumentError unless blocked_actor.is_a? Actor

        Block.create!(actor: self, blocked_actor: blocked_actor)
      end

      # Does this actor block another?
      def blocks?(blocked)
        Block.where(actor: self, blocked_actor: blocked).any?
      end

      # Is this actor blocked by another?
      def blocked_by?(actor)
        Block.where(actor: actor, blocked_actor: self).any?
      end
    end
  end
end
