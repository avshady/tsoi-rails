class AddConfirmationSentAtToAwardNominations < ActiveRecord::Migration[8.1]
  def change
    add_column :award_nominations, :confirmation_sent_at, :datetime
  end
end
