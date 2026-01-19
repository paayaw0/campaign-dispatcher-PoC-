module ApplicationHelper
  def status_badge_class(state)
    base = "badge"

    case state.to_s
    when "pending", "queued"
      "#{base} badge--pending"
    when "processing"
      "#{base} badge--processing"
    when "completed", "sent"
      "#{base} badge--success"
    when "failed"
      "#{base} badge--danger"
    else
      base
    end
  end
end
