class User < ActiveRecord::Base
  LOGIN_AS_PURPOSE = :login_as

  acts_as_authentic do |c|
    c.crypted_password_field = :password_hash
    c.crypto_provider = Adva::CryptoProviders::BCrypt
    c.transition_from_crypto_providers = [Adva::CryptoProviders::LegacySaltedSha1]
    c.perishable_token_valid_for = 24.hours
  end

  scope :verified, -> { where.not(verified_at: nil) }
  scope :admin, -> { where(admin: true) }

  has_many :memberships, dependent: :delete_all
  has_many :sites, through: :memberships

  validates_presence_of     :first_name, :email
  validates_uniqueness_of   :email, case_sensitive: false
  validates_length_of       :first_name, within: 1..40
  validates_length_of       :last_name, allow_nil: true, within: 0..40
  validates_format_of       :email, allow_nil: true,
    with: /(\A(\s*)\Z)|(\A([^@\s]+)@((?:[-a-z0-9]+\.)+[a-z]{2,})\Z)/i

  validates_presence_of     :password,                         if: :password_required?
  validates_length_of       :password, within: 12..128,     if: :password_required?
  validate                  :password_complexity,              if: :password_required?

  class << self
    def authenticate(credentials)
      user = find_by_smart_case_login_field(credentials[:email].to_s)
      return false unless user&.verified?
      user.valid_password?(credentials[:password]) ? user : false
    end

    def anonymous(attributes = {}) # FIXME rename to build_anonymous
      attributes[:anonymous] = true
      new attributes
    end

    def login_as_verifier
      Rails.application.message_verifier("login_as")
    end

    # Returns the user id carried by a /token_login token, or nil. Tokens
    # without our purpose, or past their expiry, are rejected.
    def verify_login_as_token(token)
      return nil if token.blank?
      login_as_verifier.verified(token, purpose: LOGIN_AS_PURPOSE)
    end
  end

  # Mints a token for /token_login. Short-lived by default: it is a bearer
  # credential that lands in a URL, and there is no way to revoke an individual
  # token short of rotating secret_key_base.
  def login_as_token(expires_in: 15.minutes)
    self.class.login_as_verifier.generate(
      id, purpose: LOGIN_AS_PURPOSE, expires_in: expires_in
    )
  end

  def attributes=(attributes)
    attributes.symbolize_keys!
    memberships = attributes.delete :memberships
    super.tap do
      update_memberships memberships if memberships
    end
  end

  def update_memberships(memberships)
    memberships.each do |site_id, active|
      site = Site.find(site_id)
      if active
        self.sites << site unless member_of?(site)
      else
        self.sites.delete(site) if member_of?(site)
      end
    end
  end

  def member_of?(site)
    sites.include?(site)
  end

  def verified?
    !verified_at.nil?
  end

  def verify!
    update verified_at: Time.zone.now if verified_at.nil?
  end

  # def restore!
  #   update deleted_at: nil if deleted_at
  # end

  def registered?
    !new_record? && !anonymous?
  end

  def name=(name)
    self.first_name = name
  end

  def name
    last_name ? "#{first_name} #{last_name}" : first_name
  end

  def to_s
    name
  end

  def email_with_name
    "#{name} <#{email}>"
  end

  def homepage
    return nil unless self[:homepage]

    self[:homepage][0..6] == "http://" ? self[:homepage] : "http://" + self[:homepage]
  end

  def first_name_from_email
    self.first_name.blank? && self.email ? self.email.split("@").first : self.first_name
  end

  protected

    def password_required?
      !anonymous? && (password_hash.nil? || password.present?)
    end

    def password_complexity
      return unless password.present?

      character_types = 0
      character_types += 1 if password.match?(/[a-z]/)      # lowercase
      character_types += 1 if password.match?(/[A-Z]/)      # uppercase
      character_types += 1 if password.match?(/[0-9]/)      # numbers
      character_types += 1 if password.match?(/[!@#$%^&*()_+\-=\[\]{}|;:,.<>?]/) # symbols

      if character_types < 3
        errors.add(:password, "must contain at least 3 of the following: lowercase letters, uppercase letters, numbers, or special characters")
      end
    end
end
