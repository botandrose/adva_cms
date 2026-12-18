require "rails_helper"

RSpec.describe UsersHelper, type: :helper do
  include UsersHelper

  DummyUser = Struct.new(:name, :email, :homepage) do
    def is_a?(k); k == User || super; end
  end

  it "who returns You for current user name" do
    me = DummyUser.new("John", "john@example.com", nil)
    helper.define_singleton_method(:current_user) { me }
    expect(helper.who("John")).to eq("You")
    expect(helper.who(me)).to eq("You")
  end

  it "who returns the given name when not current user" do
    me = DummyUser.new("John", "john@example.com", nil)
    helper.define_singleton_method(:current_user) { me }
    expect(helper.who("Jane")).to eq("Jane")
  end

  it "who accepts a User instance and compares by name" do
    me = DummyUser.new("John", "john@example.com", nil)
    other = DummyUser.new("Jane", "jane@example.com", nil)
    helper.define_singleton_method(:current_user) { me }
    expect(helper.who(other)).to eq("Jane")
  end

  it "gravatar_url returns the digested default avatar in test env and when email blank" do
    expect(helper.gravatar_url("user@example.com")).to match(%r{\A/assets/adva_cms/avatar-\h+\.gif\z})
    expect(helper.gravatar_url(nil)).to match(%r{\A/assets/adva_cms/avatar-\h+\.gif\z})
    expect(helper.gravatar_url("")).to match(%r{\A/assets/adva_cms/avatar-\h+\.gif\z})
  end

  it "link_to_author builds link with optional email" do
    resource = Struct.new(:author_name, :author_homepage, :author_email)
                .new("Alice", "http://example.com", "alice@example.com")
    helper.define_singleton_method(:h) { |s| s }
    html = helper.link_to_author(resource)
    expect(html).to include("Alice")
    expect(html).to include("http://example.com")
    html = helper.link_to_author(resource, include_email: true)
    expect(html).to include("alice@example.com")
  end

  it "link_to_author without homepage returns plain name and optional email" do
    resource = Struct.new(:author_name, :author_homepage, :author_email)
                .new("Bob", nil, "bob@example.com")
    helper.define_singleton_method(:h) { |s| s }
    html = helper.link_to_author(resource)
    expect(html).to eq("Bob")
    html = helper.link_to_author(resource, include_email: true)
    expect(html).to include("Bob (bob@example.com)")
  end
end
