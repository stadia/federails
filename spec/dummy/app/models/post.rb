class Post < ApplicationRecord
  include Fedipub::DataEntity
  include FederatedAndSoftDeletable

  acts_as_fedipub_data handles:                 'Note',
                       actor_entity_method:     :user,
                       soft_deleted_method:     :soft_deleted?,
                       soft_delete_date_method: :deleted_at?,
                       route_path_segment:      :posts

  validates :title, presence: true, allow_blank: false
  validates :content, presence: true, allow_blank: false

  belongs_to :user, optional: true
  has_many :comments, dependent: :destroy

  def to_activitypub_object
    Fedipub::DataTransformer::Note.to_federation self,
                                                 name:    title,
                                                 content: content
  end

  def self.handle_federated_object?(hash)
    # Only "top level" notes should be saved as Post; replies are handled by Comment
    hash['inReplyTo'].blank?
  end

  def self.from_activitypub_object(hash)
    Fedipub::Utils::Object.timestamp_attributes(hash)
                          .merge federated_url: hash['id'],
                                 title:         hash['published'] || 'A post',
                                 content:       hash['content']
  end

  def on_new_quote_request(activity)
    # This could be used to auto-approve quotes, or whatever
  end
end
