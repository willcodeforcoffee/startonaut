# A section of a Page. Each kind of widget is a subclass (STI) that implements #tag_name.
class Widget < ApplicationRecord
  TYPES = %w[TagWidget TodayWidget].freeze

  belongs_to :page
  belongs_to :tag, optional: true

  validates :type, inclusion: { in: TYPES }

  before_create :append_to_page

  # The name of the tag whose bookmarks are shown
  def tag_name
    raise NotImplementedError
  end

  def bookmarks
    page.user.bookmarks.tagged_with_all(tag_name).order(created_at: :desc)
  end

  private

  def append_to_page
    self.position = (Widget.where(page_id: page_id).maximum(:position) || -1) + 1
  end
end
