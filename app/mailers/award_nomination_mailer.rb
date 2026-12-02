# Confirmation sent to whoever filled in the Awards & Recognition nomination form.
class AwardNominationMailer < ApplicationMailer
  def confirmation(nomination)
    @nomination = nomination
    @first_name = nomination.contact_name.to_s.split.first.presence || "there"
    @reference  = format("TSOI-AW-%05d", nomination.id)

    mail to: email_address_with_name(nomination.contact_email, nomination.contact_name),
         subject: "Nomination received: #{nomination.nominee_name} · #{nomination.category}"
  end
end
