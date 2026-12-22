# Shows the latest feed articles of the bookmarks with one of the user's tags, per_page at a time
class FeedWidget < Widget
  DEFAULT_PER_PAGE = 10
  MAX_PER_PAGE = 50

  attribute :per_page, :integer, default: DEFAULT_PER_PAGE

  validates :per_page, numericality: { only_integer: true, in: 1..MAX_PER_PAGE }

  delegate :name, to: :tag, prefix: true

  def self.tagged?
    true
  end

  def feed_articles
    FeedArticle.where(bookmark_id: bookmarks.select(:id)).includes(:bookmark).recent_first
  end

  # One page of articles older than the cursor, and the cursor for the next page (see FeedArticle.page_before)
  def feed_page(cursor = nil)
    feed_articles.page_before(cursor, per_page: per_page)
  end
end
