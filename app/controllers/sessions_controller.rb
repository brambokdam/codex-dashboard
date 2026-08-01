class SessionsController < ApplicationController
  skip_before_action :require_dashboard_access
  rate_limit to: 10, within: 3.minutes, only: :create,
    with: -> { redirect_to new_session_path, alert: "Too many attempts. Try again in a few minutes." }

  def new
    redirect_to root_path if dashboard_authenticated?
  end

  def create
    if dashboard_password_valid?(params[:password])
      cookies.encrypted[DashboardAuthentication::COOKIE_NAME] = {
        value: "authenticated",
        expires: 30.days.from_now,
        httponly: true,
        same_site: :lax,
        secure: Rails.env.production?
      }
      redirect_to root_path
    else
      flash.now[:alert] = "That password is not valid."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    cookies.delete(DashboardAuthentication::COOKIE_NAME)
    redirect_to new_session_path
  end
end
