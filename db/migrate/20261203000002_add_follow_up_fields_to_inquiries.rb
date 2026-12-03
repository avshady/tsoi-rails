# Where each inquiry stands, kept on the inquiry so the list can sort and filter by it.
class AddFollowUpFieldsToInquiries < ActiveRecord::Migration[8.1]
  def change
    add_column :inquiries, :stage, :string
    add_column :inquiries, :last_contacted_at, :datetime
    add_column :inquiries, :next_follow_up_on, :date
    add_index :inquiries, :next_follow_up_on
  end
end
