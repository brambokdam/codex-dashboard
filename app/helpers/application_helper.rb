module ApplicationHelper
  def codex_status_label(status)
    status.to_s.humanize.upcase
  end

  def codex_status_class(status)
    "status-ticket status-ticket--#{status.to_s.dasherize}"
  end
end
