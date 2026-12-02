# Preview at /rails/mailers/award_nomination_mailer/confirmation (development only).
class AwardNominationMailerPreview < ActionMailer::Preview
  def confirmation
    nomination = AwardNomination.last || AwardNomination.new(
      id: 42, nomination_type: "Individual", category: "Innovative Educator",
      nominee_name: "Priya Sharma", designation: "Science teacher", school_name: "Greenfield School",
      city: "Pune", state: "Maharashtra", contact_name: "Priya Sharma", contact_email: "priya@example.com",
      contact_phone: "+91 98765 43210", achievement: "Built a hands-on lab programme.",
      evidence_links: "https://drive.google.com/example\nhttps://youtu.be/example"
    )
    AwardNominationMailer.confirmation(nomination)
  end
end
