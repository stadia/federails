class AddSharedInboxUrlToFedipubActors < ActiveRecord::Migration[7.2]
  def change
    # Forks that already ran AddSharedInboxUrlToFederailsActors (renamed to fedipub_actors afterwards) have the column
    add_column :fedipub_actors, :shared_inbox_url, :string unless column_exists?(:fedipub_actors, :shared_inbox_url)
  end
end
