class Comment < ApplicationRecord
  include Fedipub::DataEntity
  include FederatedAndSoftDeletable
  include Fedipub::Concerns::HasInteractionPolicy

  acts_as_fedipub_data handles:                 'Note',
                       actor_entity_method:     :user,
                       should_federate_method:  :federate?,
                       soft_deleted_method:     :soft_deleted?,
                       soft_delete_date_method: :deleted_at?

  automatically_approve_quotes_from Fediverse::Collection::PUBLIC

  validates :content, presence: true, allow_blank: false
  validates :post, presence: true, allow_blank: false, unless: :parent_id

  belongs_to :user, optional: true
  belongs_to :post, optional: true
  belongs_to :parent, optional: true, class_name: 'Comment', inverse_of: :answers
  has_many :answers, class_name: 'Comment', foreign_key: :parent_id, inverse_of: :parent, dependent: :destroy

  scope :parents, -> { where parent_id: nil }

  def to_activitypub_object
    Fedipub::DataTransformer::Note.to_federation self,
                                                 content: content,
                                                 custom:  {
                                                   '@context' => [
                                                     'https://purl.archive.org/miscellany',
                                                     {
                                                       Hashtag: 'as:Hashtag',
                                                     },
                                                   ],
                                                 }
  end

  def self.handle_federated_object?(hash)
    # Only replies notes should be saved as Comment
    hash['inReplyTo'].present?
  end

  def self.from_activitypub_object(hash)
    raise 'No parent defined in object' if hash['inReplyTo'].blank?

    attrs = Fedipub::Utils::Object.timestamp_attributes(hash)
                                  .merge federated_url: hash['id'],
                                         content:       hash['content']

    parent_or_post = Fedipub::Utils::Object.find_or_create! hash['inReplyTo']

    if parent_or_post.is_a? Post
      attrs[:post] = parent_or_post
    elsif parent_or_post.is_a? Comment
      attrs[:parent] = parent_or_post
    end

    attrs
  end

  def federate?
    true
  end
end
