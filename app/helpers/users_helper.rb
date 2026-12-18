module UsersHelper
  def who(name)
    name = name.name if name.is_a? User
    return current_user.name == name ? "You" : name
  end

  def gravatar_img(user, options = {})
    image_tag gravatar_url(user.email), {class: "avatar"}.merge(options)
  end

  def gravatar_url(email = nil, size = 80)
    return image_path("adva_cms/avatar.gif") if Rails.env.test? || email.blank?
    require "digest/md5"
    "https://www.gravatar.com/avatar/#{Digest::MD5.hexdigest(email)}?s=#{size}&d=mp"
  end

  def link_to_author resource, options = {}
    include_email = options[:include_email] && resource.respond_to?(:author_email)
    name = resource.author_name
    text = resource.author_homepage.blank? ? name : link_to(h(name), h(resource.author_homepage))
    text = "#{text} (#{resource.author_email})" if include_email
    text.html_safe
  end
end
