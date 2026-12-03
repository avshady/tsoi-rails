class Inquiry < ApplicationRecord
  # Where the conversation stands. Blank means nobody has been in touch yet.
  STAGES = [ "Interested", "Wants more information", "Thinking about it", "Not interested", "Converted" ].freeze

  has_many :calls, -> { chronological }, class_name: "InquiryCall", dependent: :delete_all

  validates :name, :email, :service, presence: true
  validates :email, format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :stage, inclusion: { in: STAGES }, allow_blank: true

  scope :follow_up_due, -> { where(next_follow_up_on: ..today) }

  # Follow-up dates are Indian calendar dates, whatever zone the server runs in.
  def self.today
    Time.find_zone("Asia/Kolkata").today
  end

  def stage_label
    stage.presence || (last_contacted_at ? "Contacted" : "Not contacted")
  end

  def follow_up_due?
    next_follow_up_on.present? && next_follow_up_on <= self.class.today
  end

  # A newly logged call moves the inquiry on: its response becomes the stage, and
  # the most recent call (by when it happened) sets the next follow-up date.
  def record_call(call)
    later_call_exists = calls.where("contacted_at > ?", call.contacted_at).exists?
    self.stage = call.response if call.response.present? && !later_call_exists
    self.status = "seen"
    refresh_follow_up!
  end

  def refresh_follow_up!
    latest = calls.reorder(contacted_at: :desc, id: :desc).first
    self.last_contacted_at = latest&.contacted_at
    self.next_follow_up_on = latest&.next_follow_up_on
    save!(validate: false)
  end
end
