module Fedipub
  # Model storing approval stamps.
  #
  # Stamps are created in response to interactionPolicy-related activities, such as QuoteAuthorization.
  #
  # See also:
  #  - https://codeberg.org/fediverse/fep/src/branch/main/fep/044f/fep-044f.md#QuoteAuthorization
  class ApprovalStamp < ApplicationRecord
    JSONLD_CONTEXT = {
      ApprovalStamp:     'https://w3id.org/fep/044f#ApprovalStamp',
      gts:               'https://gotosocial.org/ns#',
      interactingObject: {
        '@id':   'gts:interactingObject',
        '@type': '@id',
      },
      interactionTarget: {
        '@id':   'gts:interactionTarget',
        '@type': '@id',
      },
    }.freeze

    TYPES = [
      'QuoteAuthorization',
    ].freeze

    belongs_to :interaction_target, polymorphic: true
    belongs_to :fedipub_actor, class_name: 'Fedipub::Actor'

    validates :approval_type, inclusion: TYPES, presence: true
    validates :interacting_object_url, presence: true

    before_create :generate_uuid

    def to_param
      uuid
    end

    def federated_url
      Fedipub::Engine.routes.url_helpers.server_approval_stamp_url(self)
    end

    private

    def generate_uuid
      self.uuid = SecureRandom.uuid
    end
  end
end
