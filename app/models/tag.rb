class Tag < ApplicationRecord
  # Default tags that are created for each new user
  READ_LATER = "read later".freeze
  USER_DEFAULT_TAGS = [
    READ_LATER,
    "sunday",
    "monday",
    "tuesday",
    "wednesday",
    "thursday",
    "friday",
    "saturday"
  ].freeze

  belongs_to :user
  has_and_belongs_to_many :bookmarks
  has_many :widgets, dependent: :destroy
  has_many :widget_tags, dependent: :destroy

  validates :name, presence: true, uniqueness: { scope: :user_id }
  validates :user, presence: true

  normalizes :name, with: ->(e) { e.strip.downcase }

  scope :favorites, -> { where(favorite: true) }
  scope :read_later, -> { where(name: READ_LATER) }
  scope :today_tag, ->(time_zone = nil) { where(name: todays_name(time_zone)) }

  # The name of the current day (e.g. "monday") in the given time zone, defaulting to the
  # current user's (or the app's, UTC, when nobody is signed in)
  def self.todays_name(time_zone = nil)
    time_zone ||= Current.user&.time_zone || Time.zone
    Date::DAYNAMES[time_zone.today.wday].downcase
  end
end
