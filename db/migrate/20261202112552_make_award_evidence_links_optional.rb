# Evidence is now uploaded as files; links (e.g. to videos) are optional.
class MakeAwardEvidenceLinksOptional < ActiveRecord::Migration[8.1]
  def change
    change_column_null :award_nominations, :evidence_links, true
  end
end
