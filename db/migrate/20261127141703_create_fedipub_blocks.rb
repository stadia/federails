class CreateFedipubBlocks < ActiveRecord::Migration[8.1]
  def change
    create_table :fedipub_blocks do |t|
      t.belongs_to :actor, null: false, foreign_key: { to_table: :fedipub_actors }
      t.references :blocked_actor, null: false, foreign_key: { to_table: :fedipub_actors }
      t.timestamps
    end
  end
end
