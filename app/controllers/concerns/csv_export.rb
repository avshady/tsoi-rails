# Builds CSV downloads that open cleanly in Excel and Google Sheets. Ruby 4 no
# longer bundles the csv gem, so quoting is done here.
module CsvExport
  extend ActiveSupport::Concern

  private

  # header: array of column titles; rows: arrays of values (anything with to_s).
  def csv_document(header, rows)
    lines = [ header, *rows ].map do |row|
      row.map do |value|
        text = value.to_s
        # keep spreadsheet apps from treating submitted text as a formula
        text = "'#{text}" if text.start_with?("=", "+", "-", "@")
        %("#{text.gsub('"', '""')}")
      end.join(",")
    end
    # UTF-8 BOM so Excel opens Indian names and ₹ correctly
    "﻿" + lines.join("\r\n") + "\r\n"
  end
end
