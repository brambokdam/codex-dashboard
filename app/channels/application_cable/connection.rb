module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :dashboard_access

    def connect
      self.dashboard_access = cookies.encrypted[DashboardAuthentication::COOKIE_NAME]
      reject_unauthorized_connection unless dashboard_access == "authenticated"
    end
  end
end
