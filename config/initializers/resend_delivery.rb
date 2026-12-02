# Sends Action Mailer emails through Resend's HTTPS API (https://resend.com).
# Railway blocks outbound SMTP on its Hobby plan, so mail goes over HTTPS instead.
# Needs RESEND_API_KEY, and theschoolsofindia.org verified as a sending domain in Resend.
require "net/http"

class ResendDelivery
  ENDPOINT = URI("https://api.resend.com/emails").freeze

  attr_accessor :settings

  def initialize(settings)
    @settings = settings
  end

  def deliver!(mail)
    api_key = settings[:api_key].presence or raise "RESEND_API_KEY is not set"

    payload = {
      from: mail[:from].to_s,
      to: mail.to,
      reply_to: mail.reply_to,
      subject: mail.subject,
      html: part_body(mail, "text/html"),
      text: part_body(mail, "text/plain")
    }.compact

    request = Net::HTTP::Post.new(ENDPOINT, "Authorization" => "Bearer #{api_key}", "Content-Type" => "application/json")
    request.body = payload.to_json
    response = Net::HTTP.start(ENDPOINT.host, ENDPOINT.port, use_ssl: true, open_timeout: 5, read_timeout: 10) do |http|
      http.request(request)
    end
    raise "Resend returned #{response.code}: #{response.body.to_s.truncate(300)}" unless response.is_a?(Net::HTTPSuccess)

    response
  end

  private

  def part_body(mail, mime_type)
    part = mail.multipart? ? mail.all_parts.find { |p| p.mime_type == mime_type } : (mail if mail.mime_type == mime_type)
    part&.decoded
  end
end

ActiveSupport.on_load(:action_mailer) do
  add_delivery_method :resend, ResendDelivery, api_key: ENV["RESEND_API_KEY"]
end
