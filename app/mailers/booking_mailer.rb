class BookingMailer < ApplicationMailer
  def confirmation(booking)
    @booking = booking
    @business = booking.business
    mail subject: "Termin bestätigt: #{@business.name}", to: booking.customer.email
  end
end
