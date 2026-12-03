class CreateStops < ActiveRecord::Migration[8.1]
  def change
    create_table :stops do |t|
      t.string :time
      t.string :name
      t.text :description
      t.float :latitude
      t.float :longitude
      t.string :photo
      t.string :photo_page
      t.string :author
      t.string :license
      t.string :license_url
      t.references :message, null: false, foreign_key: true

      t.timestamps
    end

    add_column :layovers, :latitude, :float
    add_column :layovers, :longitude, :float
  end
end
