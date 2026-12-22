# Pages through the articles of a feed widget, one Turbo Frame at a time
class WidgetFeedArticlesController < ApplicationController
  # GET /widgets/1/feed_articles?before=cursor
  def index
    @widget = FeedWidget.includes(widget_tags: :tag).joins(:page).merge(Current.user.pages).find(params.expect(:widget_id))
    @feed_articles, @next_cursor = @widget.feed_page(params[:before])
  end
end
