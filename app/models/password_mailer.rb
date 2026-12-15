class PasswordMailer < ActionMailer::Base
  layout "adva_mailer"

  class << self
    def handle_user_password_reset_requested!(event)
      reset_password_email(
        user: event.object,
        site: site(event.source.site),
        reset_link: event.source.send(:url_for, action: "edit", token: event.token),
      ).deliver_now
    end

    def handle_user_password_updated!(event)
      updated_password_email(
        user: event.object,
        site: site(event.source.site),
        reset_link: event.source.send(:url_for, action: "new"),
      ).deliver_now
    end
  end

  def reset_password_email(user:, site:, reset_link:)
    @user = user
    @site = site
    @reset_link = reset_link
    mail to: user.email, from: site.email_from, subject: "Reset your password"
  end

  def updated_password_email(user:, site:, reset_link:)
    @user = user
    @site = site
    @reset_link = reset_link
    mail to: user.email, from: site.email_from, subject: "Your password was changed"
  end
end
