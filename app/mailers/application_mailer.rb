class ApplicationMailer < ActionMailer::Base
  SUMMIT_INBOX = "summit@theschoolsofindia.org".freeze

  default from: ENV.fetch("MAIL_FROM", "The Schools of India Summit <#{SUMMIT_INBOX}>"),
          reply_to: SUMMIT_INBOX
  layout "mailer"

  # Production only sends once an email service key is configured. Elsewhere
  # mail goes to the configured test/log delivery, so it is always "on".
  def self.sending_enabled?
    !Rails.env.production? || ENV["RESEND_API_KEY"].present?
  end
end
