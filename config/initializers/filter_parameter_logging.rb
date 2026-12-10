# #2 Keep secrets and personal data out of log files.
# Matching parameters show up as [FILTERED] in logs and error reports.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  :phone, :notes, :customer_note, :name, :street, :iban, :stripe
]
