module Admin
  # Logging (and removing) calls, messages and meetings against an inquiry.
  class InquiryCallsController < BaseController
    layout "admin"

    around_action :use_india_time
    before_action :set_inquiry

    def create
      @call = @inquiry.calls.build(call_params)
      if @call.save
        # Remember who is logging calls on this browser, to prefill next time.
        cookies[:inquiry_logged_by] = { value: @call.logged_by, expires: 1.year } if @call.logged_by.present?
        redirect_to admin_inquiry_path(@inquiry), notice: "Logged: #{@call.channel.downcase}, #{@call.outcome.downcase}."
      else
        @inquiry.calls.reset
        render "admin/inquiries/show", status: :unprocessable_entity
      end
    end

    def destroy
      @inquiry.calls.find(params[:id]).destroy
      redirect_to admin_inquiry_path(@inquiry), notice: "Entry removed."
    end

    private

    def set_inquiry
      @inquiry = Inquiry.find(params[:inquiry_id])
    end

    def call_params
      params.require(:inquiry_call).permit(:contacted_at, :channel, :outcome, :response, :notes, :next_follow_up_on, :logged_by)
    end

    def use_india_time(&)
      Time.use_zone("Asia/Kolkata", &)
    end
  end
end
