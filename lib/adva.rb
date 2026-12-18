require "rails"
require "will_paginate"
require "awesome_nested_set"
require "nacelle"
require "slim-rails"
require "actionpack/page_caching"
require "acts-as-taggable-on"
require "bard/tag_field"

require "rails_ext"

# load vendored gems
Dir["#{File.expand_path("#{__dir__}/../vendor/gems")}/**/lib"].each do |vendored_gem_path|
  $: << vendored_gem_path
end

require "belongs_to_cacheable"
require "cacheable_flash"
require "tags"
require "table_builder"
require "authlogic"
require "adva/crypto_providers/bcrypt"
require "adva/crypto_providers/legacy_salted_sha1"
require "adva/event"
require "adva/extensible_forms"
require "adva/override"

module Adva
  class Engine < Rails::Engine
    initializer "add assets to precompilation list" do |app|
      next unless app.config.respond_to?(:assets) && app.config.assets
      app.config.assets.precompile += %w(adva_cms.js)
      app.config.assets.precompile += %w(adva_cms/admin.css)
      app.config.assets.precompile += %w(admin.css admin.js)

      app.config.assets.precompile += %w(adva_cms/icons/tick.png adva_cms/icons/cross.png adva_cms/avatar.gif)
    end

    initializer "adva_user.init" do
      Adva::Event.observers << "PasswordMailer"
    end
  end
end
