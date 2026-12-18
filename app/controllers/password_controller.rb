class PasswordController < BaseController
  renders_with_error_proc :below_field
  layout "login"

  # iOS Safari often drops the session cookie before the form is submitted, so a valid reset token stands in for it.
  skip_forgery_protection only: :update
  before_action :verify_authenticity_token, only: :update, unless: :password_reset_user

  rate_limit to: 10, within: 3.minutes, only: :create, name: "request", with: -> { redirect_after_too_many_attempts new_password_path }
  rate_limit to: 10, within: 3.minutes, only: :update, name: "reset", with: -> { redirect_after_too_many_attempts edit_password_path(token: params[:token]) }

  def new
  end

  def create
    if user = User.find_by_email(params[:user][:email])
      user.reset_perishable_token!
      trigger_event user, :password_reset_requested, token: user.perishable_token
    end
    redirect_to "/login", notice: "If that address has an account, we've sent it a link to reset your password."
  end

  def edit
  end

  def update
    password = params.dig(:user, :password)
    if authenticated? && current_user.update(password: password)
      login_user! current_user
      trigger_event current_user, :password_updated
      redirect_to (current_user.admin? ? "/admin" : "/"), notice: "Your password was changed."
    else
      flash.now.alert = "Your password could not be changed."
      render action: :edit
    end
  end

  private

    # The token's owner must outrank the session, or anyone's own token could change a signed-in user's password.
    def current_user
      @current_user ||= password_reset_user || super
    end

    def password_reset_user
      User.find_using_perishable_token(params[:token])
    end
end
