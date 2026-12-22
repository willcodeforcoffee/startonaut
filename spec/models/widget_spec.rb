require 'rails_helper'

RSpec.describe Widget, type: :model do
  let(:user) { create(:user, timezone: "Pacific/Kiritimati") }
  let(:page) { create(:page, user: user) }

  it "is appended to the page" do
    expect([ create(:tag_widget, page: page), create(:today_widget, page: page) ].map(&:position)).to eq([ 0, 1 ])
  end

  it "starts a widget that shows a tag on the user's first tag" do
    first = create(:tag, user: user, name: "aaa")
    expect(create(:tag_widget, page: page, tag: nil).tag).to eq(first)
    expect(create(:feed_widget, page: page, tag: nil).tag).to eq(first)
    expect(create(:today_widget, page: page).tag).to be_nil
  end

  it "must be a known kind of widget" do
    expect(Widget.new(page: page)).not_to be_valid
  end

  describe TagWidget do
    it "shows the bookmarks of its tag" do
      widget = create(:tag_widget, page: page)
      bookmark = create(:bookmark, user: user, tags: [ widget.tag ])
      create(:bookmark, user: user, url: "https://other.example.com")

      expect(widget.bookmarks).to eq([ bookmark ])
    end

    it "requires a tag of the page's user" do
      user.tags.destroy_all
      expect(build(:tag_widget, page: page.reload, tag: nil)).not_to be_valid
      expect(build(:tag_widget, page: page, tag: create(:tag, user: create(:user, :with_faker_email)))).not_to be_valid
    end

    it "is removed when its tag is deleted" do
      widget = create(:tag_widget, page: page)
      today = create(:today_widget, page: page)
      widget.tag.destroy!

      expect(page.widgets.reload).to eq([ today ])
    end
  end

  describe TodayWidget do
    it "shows the bookmarks of today's tag in the user's time zone" do
      bookmark = create(:bookmark, user: user, tags: [ user.tags.find_by!(name: "monday") ])
      widget = create(:today_widget, page: page)

      # Sunday in UTC, but already Monday in Kiritimati
      travel_to Time.utc(2026, 12, 6, 23, 30) do
        expect(widget.tag_name).to eq("monday")
        expect(widget.bookmarks).to eq([ bookmark ])
      end
    end
  end

  describe FeedWidget do
    let(:widget) { create(:feed_widget, page: page) }

    it "shows 10 articles per page by default" do
      expect(FeedWidget.new.per_page).to eq(10)
    end

    it "requires between 1 and 50 articles per page" do
      expect(build(:feed_widget, page: page, per_page: 0)).not_to be_valid
      expect(build(:feed_widget, page: page, per_page: 51)).not_to be_valid
      expect(build(:feed_widget, page: page, per_page: nil)).not_to be_valid
      expect(build(:feed_widget, page: page, per_page: 50)).to be_valid
    end

    it "requires a tag of the page's user" do
      user.tags.destroy_all
      expect(build(:feed_widget, page: page.reload, tag: nil)).not_to be_valid
      expect(build(:feed_widget, page: page, tag: create(:tag, user: create(:user, :with_faker_email)))).not_to be_valid
    end

    it "pages through the articles of bookmarks with its tag, newest first" do
      widget.update!(per_page: 2)
      bookmark = create(:bookmark, :with_feed_url, user: user, tags: [ widget.tag ])
      untagged = create(:bookmark, :with_feed_url, user: user, url: "https://other.example.com")
      articles = Array.new(3) { |i| create(:feed_article, bookmark: bookmark, published_at: i.hours.ago) }
      create(:feed_article, bookmark: untagged, published_at: 1.minute.ago)

      first_page, cursor = widget.feed_page
      expect(first_page).to eq(articles.first(2))

      second_page, cursor = widget.feed_page(cursor)
      expect(second_page).to eq([ articles.last ])
      expect(cursor).to be_nil
    end
  end

  describe "extra tags" do
    let(:a) { create(:tag, user: user, name: "a") }
    let(:b) { create(:tag, user: user, name: "b") }
    let(:c) { create(:tag, user: user, name: "c") }
    let!(:bookmarks) do
      { none: [], a: [ a ], b: [ b ], both: [ a, b ] }.to_h do |key, tags|
        [ key, create(:bookmark, user: user, url: "https://#{key}.example.com", tags: tags) ]
      end
    end

    def shown(widget)
      widget.bookmarks.map { |bookmark| bookmarks.key(bookmark) }.compact.sort
    end

    {
      "and" => %i[both],
      "or" => %i[a b both],
      "nand" => %i[a b none],
      "nor" => %i[none],
      "xor" => %i[a b],
      "xnor" => %i[both none]
    }.each do |operator, expected|
      it "combines tags with #{operator.upcase}" do
        widget = create(:tag_widget, page: page, tag: a, widget_tags_attributes: [ { operator: operator, tag_id: b.id } ])
        expect(shown(widget)).to eq(expected)
        expect(widget.title).to eq("#a #{operator.upcase} #b")
      end
    end

    it "combines more than two tags from left to right" do
      only_c = create(:bookmark, user: user, url: "https://c.example.com", tags: [ c ])
      widget = create(:tag_widget, page: page, tag: a, widget_tags_attributes: [ { operator: "and", tag_id: b.id }, { operator: "or", tag_id: c.id } ])

      expect(widget.bookmarks).to contain_exactly(bookmarks[:both], only_c)
      expect(widget.title).to eq("(#a AND #b) OR #c")
    end

    it "combines today's tag with extra tags" do
      monday = user.tags.find_by!(name: "monday")
      work = create(:bookmark, user: user, url: "https://work.example.com", tags: [ monday, a ])
      create(:bookmark, user: user, url: "https://play.example.com", tags: [ monday ])
      widget = create(:today_widget, page: page, widget_tags_attributes: [ { operator: "and", tag_id: a.id } ])

      travel_to Time.utc(2026, 12, 6, 23, 30) do
        expect(widget.bookmarks).to eq([ work ])
        expect(widget.title).to eq("#monday AND #a")
      end
    end

    it "treats a missing today's tag as matching nothing" do
      user.tags.find_by!(name: "monday").destroy!
      widget = create(:today_widget, page: page, widget_tags_attributes: [ { operator: "nor", tag_id: b.id } ])

      travel_to Time.utc(2026, 12, 6, 23, 30) do
        expect(shown(widget)).to eq(%i[a none])
      end
    end

    it "requires the user's own tags and known operators, and at most #{Widget::MAX_EXTRA_TAGS} of them" do
      other_tag = create(:tag, user: create(:user, :with_faker_email))
      expect(build(:tag_widget, page: page, widget_tags_attributes: [ { operator: "and", tag_id: other_tag.id } ])).not_to be_valid
      expect(build(:tag_widget, page: page, widget_tags_attributes: [ { operator: "implies", tag_id: b.id } ])).not_to be_valid
      too_many = Array.new(Widget::MAX_EXTRA_TAGS + 1) { { operator: "or", tag_id: b.id } }
      expect(build(:tag_widget, page: page, widget_tags_attributes: too_many)).not_to be_valid
    end

    it "combines a feed widget's tag with extra tags" do
      widget = create(:feed_widget, page: page, tag: a, widget_tags_attributes: [ { operator: "xor", tag_id: b.id } ])
      articles = %i[none a b both].index_with { create(:feed_article, bookmark: bookmarks[it]) }

      expect(widget.feed_page.first).to contain_exactly(articles[:a], articles[:b])
      expect(widget.title).to eq("#a XOR #b")
    end

    it "loses an extra tag when the tag is deleted" do
      widget = create(:tag_widget, page: page, tag: a, widget_tags_attributes: [ { operator: "or", tag_id: b.id } ])
      b.destroy!
      expect(widget.reload.widget_tags).to be_empty
    end
  end
end
