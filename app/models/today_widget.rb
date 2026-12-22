# Shows the bookmarks of the current day's tag (e.g. "monday") in the user's time zone
class TodayWidget < Widget
  validates :tag_id, absence: true

  def tag_name
    page.user.todays_tag_name
  end

  def primary_tag_id
    page.user.tags.find_by(name: tag_name)&.id
  end
end
