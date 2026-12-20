require 'rails_helper'

RSpec.describe Widget, type: :model do
  let(:user) { create(:user, timezone: "Pacific/Kiritimati") }
  let(:page) { create(:page, user: user) }

  it "is appended to the page" do
    expect([ create(:tag_widget, page: page), create(:today_widget, page: page) ].map(&:position)).to eq([ 0, 1 ])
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
      expect(build(:tag_widget, page: page, tag: nil)).not_to be_valid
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
end
