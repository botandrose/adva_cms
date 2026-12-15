require "rails_helper"

RSpec.describe PasswordMailer, type: :mailer do
  let(:site) { Site.create!(name: "Test Site", host: "test.example.com", email: "noreply@test.example.com") }
  let(:user) { User.create!(first_name: "John", email: "john@example.com", password: "AAbbcc1122!!") }

  describe "#reset_password_email" do
    subject(:mail) { described_class.reset_password_email(user:, site:, reset_link: "http://test.example.com/password/edit?token=abc123") }

    it "comes from the site, addressed to the user" do
      expect(mail.to).to eq ["john@example.com"]
      expect(mail[:from].to_s).to eq "Test Site <noreply@test.example.com>"
      expect(mail.subject).to eq "Reset your password"
    end

    it "sends the link in readable text and HTML versions" do
      expect(mail.text_part.body.to_s).to include("Hi John,\n\nWe got a request", "http://test.example.com/password/edit?token=abc123")
      expect(mail.html_part.body.to_s).to include("<p>Hi John,</p>", 'href="http://test.example.com/password/edit?token=abc123"')
    end
  end

  describe "#updated_password_email" do
    subject(:mail) { described_class.updated_password_email(user:, site:, reset_link: "http://test.example.com/password/new") }

    it "says the password changed and links to a reset in case it wasn't them" do
      expect(mail.subject).to eq "Your password was changed"
      expect(mail.text_part.body.to_s).to include("Test Site account was just changed", "http://test.example.com/password/new")
      expect(mail.html_part.body.to_s).to include('href="http://test.example.com/password/new"')
    end
  end
end
