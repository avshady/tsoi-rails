module Admin
  class AwardNominationsController < BaseController
    layout "admin"

    before_action :set_nomination, only: [ :show, :update, :destroy, :resend_confirmation ]

    def index
      @nominations = AwardNomination.recent
      @nominations = @nominations.where(status: params[:status])                   if AwardNomination::STATUSES.include?(params[:status])
      @nominations = @nominations.where(nomination_type: params[:type])            if AwardNomination::TYPES.include?(params[:type])
      @nominations = @nominations.where(category: params[:category])               if params[:category].present?
      if params[:q].present?
        like = "%#{AwardNomination.sanitize_sql_like(params[:q].strip)}%"
        @nominations = @nominations.where("nominee_name LIKE :q OR school_name LIKE :q OR contact_name LIKE :q OR contact_email LIKE :q OR city LIKE :q", q: like)
      end
      @status_counts = AwardNomination.group(:status).count

      respond_to do |format|
        format.html
        format.csv do
          send_data to_csv(@nominations), filename: "award-nominations-#{Date.current}.csv", type: "text/csv"
        end
      end
    end

    def show; end

    def update
      if @nomination.update(params.require(:award_nomination).permit(:status, :admin_notes))
        redirect_to admin_award_nomination_path(@nomination), notice: "Nomination updated."
      else
        render :show, status: :unprocessable_entity
      end
    end

    def resend_confirmation
      AwardNominationMailer.confirmation(@nomination).deliver_now
      @nomination.update_column(:confirmation_sent_at, Time.current)
      redirect_to admin_award_nomination_path(@nomination), notice: "Confirmation emailed to #{@nomination.contact_email}."
    rescue StandardError => e
      Rails.logger.error("[awards] resend confirmation for nomination ##{@nomination.id} failed: #{e.class}: #{e.message}")
      redirect_to admin_award_nomination_path(@nomination), alert: "The email couldn't be sent: #{e.message.truncate(160)}"
    end

    def destroy
      @nomination.destroy
      redirect_to admin_award_nominations_path, notice: "Nomination deleted."
    end

    private

    def set_nomination
      @nomination = AwardNomination.find(params[:id])
    end

    CSV_COLUMNS = %w[id created_at status nomination_type category nominee_name designation school_name city state website
                     contact_name contact_role contact_email contact_phone achievement evidence_links evidence_notes admin_notes attribution].freeze

    def to_csv(records)
      rows = [ CSV_COLUMNS ] + records.map do |n|
        CSV_COLUMNS.map do |col|
          value = n.public_send(col).to_s
          # keep spreadsheet apps from treating submitted text as a formula
          value.start_with?("=", "+", "-", "@") ? "'#{value}" : value
        end
      end
      # UTF-8 BOM so Excel opens Indian names and ₹ correctly
      "\uFEFF" + rows.map { |row| row.map { |v| %("#{v.gsub('"', '""')}") }.join(",") }.join("\r\n") + "\r\n"
    end
  end
end
