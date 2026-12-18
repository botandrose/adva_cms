require "rails_helper"

RSpec.describe UsersHelper, type: :helper do
  before { allow(Rails.env).to receive(:test?).and_return(false) }

  it "gravatar_url points at Gravatar, with its own silhouette as the fallback" do
    expect(helper.gravatar_url("user@example.com", 42)).to eq("https://www.gravatar.com/avatar/b58996c504c5638798eb6b511e6f49af?s=42&d=mp")
  end

  it "gravatar_url returns the digested default avatar when email blank" do
    expect(helper.gravatar_url(nil)).to match(%r{\A/assets/adva_cms/avatar-\h+\.gif\z})
    expect(helper.gravatar_url("")).to match(%r{\A/assets/adva_cms/avatar-\h+\.gif\z})
  end

  it "gravatar_img builds an avatar image tag from the gravatar url" do
    img = helper.gravatar_img(Struct.new(:email).new("user@example.com"))
    expect(img).to include('class="avatar"')
    expect(img).to include('src="https://www.gravatar.com/avatar/b58996c504c5638798eb6b511e6f49af?s=80&amp;d=mp"')
  end
end
