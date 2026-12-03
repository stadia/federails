class AddFederatedUrlToFedipubActivities < ActiveRecord::Migration[7.2]
  def change
    add_column :fedipub_activities, :federated_url, :string
    add_index :fedipub_activities, :federated_url
  end
end
