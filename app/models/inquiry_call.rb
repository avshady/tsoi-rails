# One time the team got in touch about an inquiry: how, how it went, what they said.
class InquiryCall < ApplicationRecord
  CHANNELS = [ "Phone call", "WhatsApp", "Email", "Meeting" ].freeze
  OUTCOMES = [ "Spoke to them", "No answer", "Busy, asked to call back", "Left a message", "Wrong number" ].freeze

  belongs_to :inquiry

  validates :contacted_at, presence: true
  validates :channel, inclusion: { in: CHANNELS }
  validates :outcome, inclusion: { in: OUTCOMES }
  validates :response, inclusion: { in: Inquiry::STAGES }, allow_blank: true
  validates :notes, length: { maximum: 5000 }
  validates :logged_by, length: { maximum: 100 }

  after_create_commit { inquiry.record_call(self) }
  after_destroy_commit { inquiry.refresh_follow_up! }

  scope :chronological, -> { order(contacted_at: :desc, id: :desc) }
end
