# Public Awards & Recognition nomination form on /summit. Submissions land in
# the admin CMS under Award Nominations.
class AwardNominationsController < ApplicationController
  ATTRIBUTION_KEYS = %w[utm_source utm_medium utm_campaign utm_content utm_term fbclid li_fat_id].freeze

  rate_limit to: 5, within: 10.minutes, only: :create,
             with: -> { redirect_to summit_path(anchor: "awards"), alert: "Too many nominations from this connection. Please try again in a few minutes." }

  def create
    # Hidden field real visitors never see: a filled value means a bot.
    if params[:company_url].present?
      redirect_to "/thank-you"
      return
    end

    @award_nomination = AwardNomination.new(nomination_params)
    @award_nomination.attribution = ATTRIBUTION_KEYS.filter_map { |k| "#{k}: #{params[k]}" if params[k].present? }.join(" · ").presence

    if save_with_uploads(@award_nomination)
      first_name = @award_nomination.contact_name.split.first.presence || "there"
      emailed = send_confirmation(@award_nomination)
      flash[:notice] = "Thanks #{first_name}! We've received the nomination for #{@award_nomination.nominee_name} " \
                       "(#{@award_nomination.category}). " +
                       (emailed ? "A confirmation is on its way to #{@award_nomination.contact_email}. " : "") +
                       "Our team will review it and be in touch."
      flash[:back_path]  = summit_path(anchor: "awards")
      flash[:back_label] = "Back to the Summit"
      redirect_to "/thank-you"
    else
      render "pages/summit", layout: false, status: :unprocessable_entity
    end
  end

  private

  # Files are written to storage while the nomination is saved. If storage fails,
  # keep the visitor on the form with a clear message instead of an error page.
  def save_with_uploads(nomination)
    nomination.save
  rescue StandardError => e
    Rails.logger.error("[awards] saving nomination with uploads failed: #{e.class}: #{e.message}")
    nomination.errors.add(:base, "We couldn't upload your files just now. Please try again, or email them to #{ApplicationMailer::SUMMIT_INBOX}")
    false
  end

  # The nomination is already saved; a mail failure must never lose it or show the visitor an error.
  def send_confirmation(nomination)
    return false unless AwardNominationMailer.sending_enabled?

    AwardNominationMailer.confirmation(nomination).deliver_now
    nomination.update_column(:confirmation_sent_at, Time.current)
    true
  rescue StandardError => e
    Rails.logger.error("[awards] confirmation email for nomination ##{nomination.id} failed: #{e.class}: #{e.message}")
    false
  end

  def nomination_params
    params.require(:award_nomination).permit(
      :nomination_type, :category, :nominee_name, :school_name, :designation, :city, :state, :website,
      :contact_name, :contact_email, :contact_phone, :contact_role, :achievement, :evidence_links, :evidence_notes, :consent,
      evidence_files: []
    )
  end
end
