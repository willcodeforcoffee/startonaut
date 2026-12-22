class User < ApplicationRecord
  has_secure_password
  has_many :sessions, dependent: :destroy
  has_many :bookmarks, dependent: :destroy
  has_many :pages, dependent: :destroy
  has_many :widgets, through: :pages
  has_many :tags, dependent: :destroy

  validates :email_address, presence: true, uniqueness: true
  validates :password, length: { minimum: 6 }, if: -> { new_record? || !password.blank? }
  validates :timezone, presence: true, inclusion: { in: ->(_) { User.timezone_names } }

  normalizes :email_address, with: ->(e) { e.strip.downcase }

  attribute :timezone, :string, default: "UTC"

  after_create :create_default_tags

  # All time zone identifiers, e.g. "UTC" or "America/New_York"
  def self.timezone_names
    TZInfo::Timezone.all_identifiers.sort
  end

  # The time zones grouped by their standard (non-DST) UTC offset, for a grouped select.
  # Computing the offsets is slow, so the result is cached for a day.
  def self.timezone_groups
    Rails.cache.fetch("users/timezone_groups", expires_in: 1.day) do
      timezone_names
        .map { |identifier| [ identifier, ActiveSupport::TimeZone[identifier]&.utc_offset ] }
        .sort_by { |identifier, offset| [ offset || 0, identifier ] }
        .group_by { |_identifier, offset| offset }
        .map { |offset, pairs| [ offset_label(offset), pairs.map { |identifier, _offset| [ identifier, identifier ] } ] }
    end
  end

  def self.offset_label(offset)
    sign = offset.negative? ? "-" : "+"
    hours, minutes = offset.abs.divmod(3600)
    format("(GMT%s%02d:%02d)", sign, hours, minutes / 60)
  end

  # The user's time zone as an ActiveSupport::TimeZone, falling back to the app default
  def time_zone
    ActiveSupport::TimeZone[timezone] || Time.zone
  end

  # The custom page the user lands on, or nil when they use the built-in Start Page
  def home_page
    pages.find_by(home: true)
  end

  # The name of the day (e.g. "monday") in the user's time zone
  def todays_tag_name
    Tag.todays_name(time_zone)
  end

  private

  def create_default_tags
    CreateDefaultUserTagsJob.perform_later(id)
  end
end
