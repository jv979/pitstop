class CreateLayovers < ActiveRecord::Migration[8.1]
  def change
    create_table :layovers do |t|
      t.string :airport
      t.integer :layover_minutes
      t.integer :itinerary_minutes
      t.text :recommendations
      t.references :chat, null: false, foreign_key: true

      t.timestamps
    end
  end
end
