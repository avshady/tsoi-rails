class CreateAwardNominations < ActiveRecord::Migration[8.1]
  def change
    create_table :award_nominations do |t|
      t.string :nomination_type, null: false      # School / Individual
      t.string :category, null: false
      t.string :nominee_name, null: false         # the school, or the person
      t.string :school_name                       # the person's school (individual nominations)
      t.string :designation
      t.string :city, null: false
      t.string :state
      t.string :website
      t.string :contact_name, null: false
      t.string :contact_email, null: false
      t.string :contact_phone, null: false
      t.string :contact_role
      t.text :achievement, null: false
      t.text :evidence_links, null: false
      t.text :evidence_notes
      t.text :attribution
      t.string :status, null: false, default: "new"
      t.text :admin_notes
      t.timestamps
    end
    add_index :award_nominations, :status
    add_index :award_nominations, :category
  end
end
