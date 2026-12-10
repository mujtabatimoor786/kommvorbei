class PasswordsMailer < ApplicationMailer
  def reset(user)
    @user = user
    mail subject: "Dein Link zum Zurücksetzen des Passworts", to: user.email_address
  end
end
