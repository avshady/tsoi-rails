# A log of each time the team got in touch with someone who sent an inquiry:
# how they were contacted, how it went, their response and the next follow-up.
class CreateInquiryCalls < ActiveRecord::Migration[8.1]
  def change
    create_table :inquiry_calls do |t|
      t.references :inquiry, null: false, foreign_key: { on_delete: :cascade }
      t.datetime :contacted_at, null: false
      t.string :channel, null: false
      t.string :outcome, null: false
      t.string :response
      t.text :notes
      t.date :next_follow_up_on
      t.string :logged_by
      t.timestamps
    end
  end
end
