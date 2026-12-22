# A section of a Page. Each kind of widget is a subclass (STI) that implements #tag_name.
class Widget < ApplicationRecord
  TYPES = %w[TagWidget TodayWidget FeedWidget].freeze

  belongs_to :page
  belongs_to :tag, optional: true

  validates :type, inclusion: { in: TYPES }

  before_validation :set_default_tag, on: :create, if: :tagged?
  validate :tag_belongs_to_page_user, if: :tagged?
  before_create :append_to_page

  # Whether this kind of widget shows one of the user's tags
  def self.tagged?
    false
  end

  def tagged?
    self.class.tagged?
  end

  # The name of the tag whose bookmarks are shown
  def tag_name
    raise NotImplementedError
  end

  def bookmarks
    page.user.bookmarks.tagged_with_all(tag_name).order(created_at: :desc)
  end

  private

  # A new widget starts on the user's first tag, which can be changed in the page editor
  def set_default_tag
    self.tag ||= page&.user&.tags&.order(:name)&.first
  end

  def tag_belongs_to_page_user
    errors.add(:tag, "must be one of your tags") unless tag && tag.user_id == page&.user_id
  end

  def append_to_page
    self.position = (Widget.where(page_id: page_id).maximum(:position) || -1) + 1
  end
end
