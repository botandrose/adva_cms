require "rails_helper"

RSpec.describe "Resetting a forgotten password", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:site) { Site.create!(name: "Map Collection", title: "Map Collection", host: "reset.example.com", email: "carto@reset.example.com") }
  let!(:editor) { User.create!(first_name: "Pat", email: "pat@example.com", password: "AAbbcc1122!!", verified_at: Time.now, admin: true) }

  before do
    host! site.host
    allow_any_instance_of(ActionController::Base).to receive(:trigger_event).and_call_original
    ActionMailer::Base.deliveries.clear
  end

  def emails = ActionMailer::Base.deliveries

  def notice = JSON.parse(CGI.unescape(cookies["flash"]))["notice"]

  def reset_link
    emails.last.text_part.body.to_s[%r{http://reset\.example\.com/password/edit\?token=\S+}]
  end

  it "emails a link that lets an editor choose a new password" do
    post "/password", params: { user: { email: editor.email } }
    expect(response).to redirect_to("/login")
    expect(notice).to eq "If that address has an account, we've sent it a link to reset your password."

    email = emails.last
    expect(email.to).to eq ["pat@example.com"]
    expect(email[:from].to_s).to eq "Map Collection <carto@reset.example.com>"
    expect(email.subject).to eq "Reset your password"
    expect(email.text_part.body.to_s).to include("Hi Pat,", "Map Collection account", "This link expires in 24 hours.")
    expect(email.html_part.body.to_s).to include(%(href="#{reset_link}"), "Reset password")
    expect(email.text_part.body.to_s).not_to match(/code/i)

    get reset_link
    expect(response.body).to include('name="user[password]"')
    expect(response.body).not_to include('type="text" name="token"')

    put "/password", params: { user: { password: "NewPass1122!!" }, token: reset_link[/token=(\S+)/, 1] }
    expect(response).to redirect_to("/admin")
    expect(editor.reload.valid_password?("NewPass1122!!")).to be true

    email = emails.last
    expect(email.subject).to eq "Your password was changed"
    expect(email.text_part.body.to_s).to include("Hi Pat,", "http://reset.example.com/password/new")
  end

  it "gives an unknown address the same answer, and sends nothing" do
    post "/password", params: { user: { email: "nobody@example.com" } }
    expect(response).to redirect_to("/login")
    expect(notice).to eq "If that address has an account, we've sent it a link to reset your password."
    expect(emails).to be_empty
  end

  it "offers a new link when the old one has expired" do
    post "/password", params: { user: { email: editor.email } }
    link = reset_link
    travel 25.hours

    get link
    expect(response.body).to include("This link has expired", 'href="/password/new"')
    expect(response.body).not_to include('name="user[password]"')
  end

  it "won't reuse a link once the password is changed" do
    post "/password", params: { user: { email: editor.email } }
    link = reset_link
    get link
    put "/password", params: { user: { password: "NewPass1122!!" }, token: link[/token=(\S+)/, 1] }
    delete "/logout"

    get link
    expect(response.body).to include("This link has expired")
  end
end
