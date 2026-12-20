# Shows the bookmarks of the current day's tag (e.g. "monday") in the user's time zone
class TodayWidget < Widget
  def tag_name
    page.user.todays_tag_name
  end
end
