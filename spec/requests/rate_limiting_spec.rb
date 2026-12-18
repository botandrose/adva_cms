require "rails_helper"

RSpec.describe "Rate limiting", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:site) { Site.find_by_host("site-with-pages.com") || Site.create!(name: "site with pages", title: "site with pages title", host: "site-with-pages.com") }
  let!(:user) { User.find_by_email("a-user@example.com") || User.create!(first_name: "a user", email: "a-user@example.com", password: "AAbbcc1122!!", verified_at: Time.now) }

  before { host! site.host }

  def alert = JSON.parse(CGI.unescape(cookies["flash"]))["alert"]

  it "sends a visitor back to the login form after ten tries, even with the right password, until three minutes pass" do
    10.times { post "/session", params: { user: { email: user.email, password: "wrong" } } }
    expect(response).to have_http_status(:ok)

    post "/session", params: { user: { email: user.email, password: "AAbbcc1122!!" }, return_to: "/admin" }
    expect(response).to redirect_to("/login?return_to=%2Fadmin")
    expect(alert).to include "Too many attempts. Please wait a few minutes and try again."

    travel 3.minutes + 1.second
    post "/session", params: { user: { email: user.email, password: "AAbbcc1122!!" }, return_to: "/admin" }
    expect(response).to redirect_to("/admin")
  end

  it "sends a visitor back to the reset request form after ten requests, until three minutes pass" do
    10.times { post "/password", params: { user: { email: user.email } } }
    expect(response).to redirect_to("/login")

    expect { post "/password", params: { user: { email: user.email } } }.not_to change { user.reload.perishable_token }
    expect(response).to redirect_to("/password/new")
    expect(alert).to include "Too many attempts. Please wait a few minutes and try again."

    travel 3.minutes + 1.second
    post "/password", params: { user: { email: user.email } }
    expect(response).to redirect_to("/login")
  end

  it "sends a visitor back to the new password form after ten tries, until three minutes pass" do
    user.reset_perishable_token!
    token = user.perishable_token
    10.times { put "/password", params: { user: { password: "weak" }, token: token } }
    expect(response).to have_http_status(:ok)

    put "/password", params: { user: { password: "NewPass1122!!" }, token: token }
    expect(response).to redirect_to("/password/edit?token=#{token}")
    expect(alert).to include "Too many attempts. Please wait a few minutes and try again."
    expect(user.reload.valid_password?("NewPass1122!!")).to be_falsey

    travel 3.minutes + 1.second
    put "/password", params: { user: { password: "NewPass1122!!" }, token: token }
    expect(response).to redirect_to("/")
    expect(user.reload.valid_password?("NewPass1122!!")).to be_truthy
  end
end
