# A section of a Page. Each kind of widget is a subclass (STI) that implements #tag_name.
# Its bookmarks are those with that tag, combined left to right with any extra tags (widget_tags):
# "a AND b OR c" means "(a AND b) OR c".
class Widget < ApplicationRecord
  TYPES = %w[TagWidget TodayWidget FeedWidget].freeze
  MAX_EXTRA_TAGS = 5

  belongs_to :page
  belongs_to :tag, optional: true
  has_many :widget_tags, -> { order(:id) }, inverse_of: :widget, dependent: :destroy

  accepts_nested_attributes_for :widget_tags, allow_destroy: true

  validates :type, inclusion: { in: TYPES }
  validate :extra_tags_belong_to_page_user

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

  # The id of the tag that comes first, before any extra tags
  def primary_tag_id
    tag_id
  end

  # The extra tags, without those that are about to be removed
  def extra_tags
    widget_tags.reject(&:marked_for_destruction?)
  end

  def bookmarks
    page.user.bookmarks.where(tag_condition_sql).order(created_at: :desc)
  end

  # e.g. "#ruby", or "(#ruby AND #rails) OR #python"
  def title
    extra_tags.each_with_index.reduce("##{tag_name}") do |title, (widget_tag, index)|
      title = "(#{title})" if index.positive?
      "#{title} #{widget_tag.operator.upcase} ##{widget_tag.tag.name}"
    end
  end

  private

  # A SQL condition on bookmarks for the tags, folded left to right
  def tag_condition_sql
    extra_tags.reduce(has_tag_sql(primary_tag_id)) do |sql, widget_tag|
      WidgetTag.combine_sql(widget_tag.operator, sql, has_tag_sql(widget_tag.tag_id))
    end
  end

  def has_tag_sql(tag_id)
    return "(1 = 0)" unless tag_id

    Widget.sanitize_sql_array([
      "EXISTS (SELECT 1 FROM bookmarks_tags WHERE bookmarks_tags.bookmark_id = bookmarks.id AND bookmarks_tags.tag_id = ?)",
      tag_id
    ])
  end

  def extra_tags_belong_to_page_user
    errors.add(:base, "You can add at most #{MAX_EXTRA_TAGS} extra tags") if extra_tags.size > MAX_EXTRA_TAGS
    if extra_tags.any? { |widget_tag| widget_tag.tag && widget_tag.tag.user_id != page&.user_id }
      errors.add(:base, "Extra tags must be your own tags")
    end
  end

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
