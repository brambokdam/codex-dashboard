module DashboardAuthentication
  extend ActiveSupport::Concern

  COOKIE_NAME = :codex_dashboard_access

  included do
    before_action :require_dashboard_access
    helper_method :dashboard_authenticated?
  end

  private

  def require_dashboard_access
    redirect_to new_session_path unless dashboard_authenticated?
  end

  def dashboard_authenticated?
    cookies.encrypted[COOKIE_NAME] == "authenticated"
  end

  def dashboard_password_valid?(candidate)
    expected = ENV.fetch("DASHBOARD_PASSWORD", Rails.env.production? ? "" : "codex")
    return false if expected.blank? || candidate.to_s.bytesize != expected.bytesize

    ActiveSupport::SecurityUtils.secure_compare(candidate.to_s, expected)
  end
end
