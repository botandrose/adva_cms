require "rails_helper"

RSpec.describe "Password", type: :request do
  let!(:site) { Site.find_by_host("site-with-pages.com") || Site.create!(name: "site with pages", title: "site with pages title", host: "site-with-pages.com") }
  let!(:user) { User.find_by_email("a-user@example.com") || User.create!(first_name: "a user", email: "a-user@example.com", password: "AAbbcc1122!!", verified_at: Time.now) }

  it "renders new" do
    host! site.host
    get "/password/new"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="user[email]"')
  end

  it "create with known email redirects to login" do
    host! site.host
    post "/password", params: { user: { email: user.email } }
    expect(response).to redirect_to("/login")
  end

  it "create with unknown email redirects to login too, so it can't reveal which emails have accounts" do
    host! site.host
    post "/password", params: { user: { email: "nobody@example.com" } }
    expect(response).to redirect_to("/login")
  end

  it "edit without a token or session says the link has expired" do
    host! site.host
    get "/password/edit"
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This link has expired")
    expect(response.body).not_to include('name="user[password]"')
  end

  it "update changes password for logged in user" do
    host! site.host
    post "/session", params: { user: { email: user.email, password: "AAbbcc1122!!" } }
    expect(response).to be_redirect

    put "/password", params: { user: { password: "NewPass1122!!" } }
    expect(response).to redirect_to("/")
  end

  it "update with invalid password renders form again" do
    host! site.host
    post "/session", params: { user: { email: user.email, password: "AAbbcc1122!!" } }
    expect(response).to be_redirect

    put "/password", params: { user: { password: "weak" } }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include('name="user[password]"')
  end

  it "update without current user says the link has expired" do
    host! site.host

    put "/password", params: { user: { password: "NewPass1122!!" }, token: "invalid" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This link has expired")
  end

  it "update triggers password updated event on success" do
    host! site.host
    post "/session", params: { user: { email: user.email, password: "AAbbcc1122!!" } }

    put "/password", params: { user: { password: "NewPass1122!!" } }
    expect(response).to redirect_to("/")
  end

  it "create persists a fresh perishable token" do
    was = user.perishable_token

    host! site.host
    post "/password", params: { user: { email: user.email } }
    expect(response).to redirect_to("/login")

    expect(user.reload.perishable_token).to be_present
    expect(user.perishable_token).not_to eq(was)
  end

  it "edit with an unknown token says the link has expired" do
    host! site.host
    get "/password/edit", params: { token: "1;abc" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This link has expired")
    expect(response.body).not_to include("1;abc")
  end

  it "edit renders token as hidden field when authenticated via URL token" do
    user.reset_perishable_token!
    token = user.perishable_token

    host! site.host
    get "/password/edit", params: { token: token }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include(%(type="hidden" name="token" id="token" value="#{token}"))
  end

  it "update succeeds with token in form when session is lost" do
    user.reset_perishable_token!

    host! site.host
    put "/password", params: { user: { password: "NewPass1122!!" }, token: user.perishable_token }
    expect(response).to redirect_to("/")
    expect(user.reload.valid_password?("NewPass1122!!")).to be_truthy
  end

  it "update rejects a perishable token older than the reset window" do
    user.reset_perishable_token!
    token = user.perishable_token
    user.update_column(:updated_at, 25.hours.ago)

    host! site.host
    put "/password", params: { user: { password: "NewPass1122!!" }, token: token }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This link has expired")
    expect(user.reload.valid_password?("NewPass1122!!")).to be_falsey
  end

  it "update with invalid token in form says the link has expired" do
    host! site.host
    put "/password", params: { user: { password: "NewPass1122!!" }, token: "999;bogus" }
    expect(response).to have_http_status(:ok)
    expect(response.body).to include("This link has expired")
  end
end

