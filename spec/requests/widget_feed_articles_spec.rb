require 'rails_helper'

# Follows the "Load more" link at the bottom of a feed widget the way Turbo does: into the frame
# that contains it.
RSpec.describe "Feed widget articles", type: :request do
  let(:user) { create(:user) }
  let(:page) { create(:page, user: user, name: "News") }
  let(:widget) { create(:feed_widget, page: page, per_page: 4) }
  let(:bookmark) { create(:bookmark, :with_feed_url, user: user, tags: [ widget.tag ]) }
  let(:base_time) { Time.zone.parse("2026-11-01 12:00:00") }
  # Two share a timestamp across the first page boundary
  let!(:articles) do
    Array.new(10) { |i| create(:feed_article, bookmark: bookmark, published_at: base_time - [ i, 4 ].min.minutes - (i > 4 ? i.minutes : 0)) }
  end

  before { sign_in_as(user) }

  def article_ids(html)
    html.css("[id^='feed_article_']").map { |node| node[:id].delete_prefix("feed_article_").to_i }
  end

  def newest_first_ids
    articles.map(&:reload).sort_by { |article| [ article.published_at, article.id ] }.reverse.map(&:id)
  end

  it "shows the first page on the custom page and loads the rest with the Load more link" do
    get "/pages/news"
    html = Nokogiri::HTML(response.body)
    seen_ids = article_ids(html)
    page_sizes = [ seen_ids.size ]

    while (link = html.at_css("a[data-turbo-frame]"))
      frame_id = link["data-turbo-frame"]
      get link[:href], headers: { "Turbo-Frame" => frame_id }
      expect(response).to be_successful

      html = Nokogiri::HTML(response.body)
      expect(html.at_css("turbo-frame##{frame_id}")).to be_present
      page_sizes << article_ids(html).size
      seen_ids.concat(article_ids(html))
      raise "paging did not terminate" if page_sizes.size > 10
    end

    expect(seen_ids).to eq(newest_first_ids)
    expect(page_sizes).to eq([ 4, 4, 2 ])
    expect(response.body).to include("No more articles.")
  end

  it "keeps the frames of different widgets apart" do
    other = create(:feed_widget, page: page, tag: widget.tag, per_page: 4)
    get "/pages/news"
    frame_ids = Nokogiri::HTML(response.body).css("a[data-turbo-frame]").map { it["data-turbo-frame"] }

    expect(frame_ids.size).to eq(2)
    expect(frame_ids.map { it[/\A[a-z_]+_\d+/] }).to eq([ "feed_widget_#{widget.id}", "feed_widget_#{other.id}" ])
  end

  it "titles the widget and its Load more link with the combined tags" do
    widget.widget_tags.create!(operator: "or", tag: create(:tag, user: user, name: "extra"))
    get "/pages/news"
    expect(response.body).to include("##{widget.tag.name} OR #extra feed</h2>", %(aria-label="Load more articles from ##{widget.tag.name} OR #extra"))
  end

  it "says when there are no articles" do
    widget.update!(tag: create(:tag, user: user, name: "empty"))
    get "/pages/news"
    expect(response.body).to include("#empty feed", "No articles from bookmarks with this tag yet.")
  end

  it "does not show another user's widget" do
    other_widget = create(:feed_widget, page: create(:page, user: create(:user, :with_faker_email)))
    get widget_feed_articles_path(other_widget)
    expect(response).to have_http_status(:not_found)
  end

  it "responds with 404 for a widget that is not a feed" do
    get widget_feed_articles_path(create(:tag_widget, page: page))
    expect(response).to have_http_status(:not_found)
  end
end
