# Shows the bookmarks of one of the user's tags
class TagWidget < Widget
  delegate :name, to: :tag, prefix: true

  def self.tagged?
    true
  end
end
