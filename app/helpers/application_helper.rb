module ApplicationHelper
  def euros(cents)
    number_to_currency(cents.to_i / 100.0, unit: "€", format: "%n %u", separator: ",", delimiter: ".", strip_insignificant_zeros: true)
  end

  def duration_label(minutes)
    minutes >= 60 ? "#{(minutes / 60.0).round(1).to_s.sub(/\.0\z/, '').tr('.', ',')} Std" : "#{minutes} Min"
  end

  def initials(name)
    name.to_s.split.first(2).map { |w| w[0] }.join.upcase
  end

  WEEKDAYS = %w[So Mo Di Mi Do Fr Sa].freeze
  def weekday_short(date) = WEEKDAYS[date.wday]

  def long_date(time)
    I18n.l(time.to_date, format: "%A, %-d. %B %Y")
  rescue I18n::ArgumentError
    time.strftime("%d.%m.%Y")
  end

  def status_pill(booking)
    label, css = {
      "confirmed" => [ "Bestätigt", "pill--coral" ], "pending" => [ "Offen", "pill--grey" ],
      "completed" => [ "Erschienen", "pill--teal" ], "no_show" => [ "Nicht erschienen", "pill--grey" ],
      "cancelled" => [ "Abgesagt", "pill--grey" ]
    }.fetch(booking.status)
    tag.span(label, class: "pill #{css}")
  end
end
