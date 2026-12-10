class ApplicationMailer < ActionMailer::Base
  default from: -> { ENV.fetch("MAIL_FROM", "Kommvorbei <hallo@kommvorbei.de>") }
  layout "mailer"
end
