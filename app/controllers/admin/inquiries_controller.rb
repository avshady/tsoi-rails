module Admin
  class InquiriesController < BaseController
    include CsvExport
    layout "admin"

    # The team works in India: show and enter call times in IST.
    around_action :use_india_time
    before_action :set_inquiry, only: [ :show, :update, :destroy ]

    def index
      @stage_counts = Inquiry.group(:stage).count
      @due_count = Inquiry.follow_up_due.count
      @inquiries = Inquiry.order(created_at: :desc)
      @inquiries = @inquiries.follow_up_due.reorder(:next_follow_up_on) if params[:view] == "due"
      if params[:stage] == "none"
        @inquiries = @inquiries.where(stage: [ nil, "" ])
      elsif Inquiry::STAGES.include?(params[:stage])
        @inquiries = @inquiries.where(stage: params[:stage])
      end
      if params[:q].present?
        like = "%#{Inquiry.sanitize_sql_like(params[:q].strip)}%"
        @inquiries = @inquiries.where("name LIKE :q OR email LIKE :q OR phone LIKE :q OR school_name LIKE :q", q: like)
      end
      respond_to do |format|
        format.html do
          # Mark all as read when viewed
          Inquiry.where(status: "new").update_all(status: "seen")
        end
        format.csv do
          send_data inquiries_csv(@inquiries.includes(:calls)), filename: "inquiries-#{Inquiry.today}.csv", type: "text/csv"
        end
      end
    end

    def show
      @call = @inquiry.calls.build(contacted_at: Time.current.change(sec: 0), channel: "Phone call", logged_by: cookies[:inquiry_logged_by])
      @inquiry.calls.reset
      @inquiry.update_column(:status, "seen") if @inquiry.status == "new"
    end

    # Manual stage change, for when things move on without a logged call.
    def update
      if @inquiry.update(stage: params.dig(:inquiry, :stage).presence)
        redirect_to admin_inquiry_path(@inquiry), notice: "Stage updated."
      else
        redirect_to admin_inquiry_path(@inquiry), alert: @inquiry.errors.full_messages.to_sentence
      end
    end

    def destroy
      @inquiry.destroy
      flash[:notice] = "Inquiry deleted."
      redirect_to admin_inquiries_path
    end

    private

    def set_inquiry
      @inquiry = Inquiry.find(params[:id])
    end

    CSV_HEADER = [ "ID", "Received (IST)", "Name", "Email", "Phone", "School / organisation", "Service", "Message",
                   "Stage", "Last contact (IST)", "Next follow-up", "Calls logged", "Latest call", "Latest notes", "Call log" ].freeze

    def inquiries_csv(inquiries)
      rows = inquiries.map do |inq|
        calls = inq.calls.to_a # newest first
        latest = calls.first
        [
          inq.id, inq.created_at.strftime("%Y-%m-%d %H:%M"), inq.name, inq.email, inq.phone, inq.school_name,
          inq.service, inq.message, inq.stage_label, inq.last_contacted_at&.strftime("%Y-%m-%d %H:%M"),
          inq.next_follow_up_on&.strftime("%Y-%m-%d"), calls.size,
          (latest && [ latest.channel, latest.outcome, latest.response ].compact_blank.join(" · ")),
          latest&.notes,
          calls.map { |c| call_line(c) }.join("\n")
        ]
      end
      csv_document(CSV_HEADER, rows)
    end

    def call_line(call)
      parts = [ call.contacted_at.strftime("%-d %b %Y %-l:%M %p"), call.channel, call.outcome, call.response,
                ("by #{call.logged_by}" if call.logged_by.present?), call.notes.to_s.squish.presence ]
      parts.compact_blank.join(" · ")
    end

    def use_india_time(&)
      Time.use_zone("Asia/Kolkata", &)
    end
  end
end
