require 'rails_helper'

RSpec.describe Page, type: :model do
  let(:user) { create(:user) }

  describe "segment" do
    it "defaults to the name, lowercased, with underscores for spaces and without invalid characters" do
      expect(create(:page, user: user, name: "My Work & Play!").segment).to eq("my_work_play")
    end

    it "cleans up a custom segment" do
      expect(create(:page, user: user, segment: " Some Page/? ").segment).to eq("some_page")
    end

    it "is kept when the name changes" do
      page = create(:page, user: user, name: "Work")
      page.update!(name: "Office")
      expect(page.segment).to eq("work")
    end

    it "is required when the name has no usable characters" do
      page = build(:page, user: user, name: "日本語")
      expect(page).not_to be_valid
      expect(page.errors[:segment]).to be_present
    end
  end

  describe "uniqueness" do
    before { create(:page, user: user, name: "Work", segment: "work") }

    it "rejects a duplicate name or segment for the same user" do
      expect(build(:page, user: user, name: "Work", segment: "other")).not_to be_valid
      expect(build(:page, user: user, name: "Other", segment: "work")).not_to be_valid
    end

    it "allows the same name and segment for another user" do
      expect(build(:page, user: create(:user, :with_faker_email), name: "Work")).to be_valid
    end
  end

  it "requires a name" do
    page = build(:page, user: user, name: " ")
    expect(page).not_to be_valid
    expect(page.errors.attribute_names).to eq([ :name ])
  end

  it "allows one home page per user" do
    other_users_page = create(:page, user: create(:user, :with_faker_email), home: true)
    first = create(:page, user: user, home: true)
    second = create(:page, user: user, home: true)

    expect(user.home_page).to eq(second)
    expect(first.reload).not_to be_home
    expect(other_users_page.reload).to be_home
  end

  describe "#move_widget" do
    let(:page) { create(:page, user: user) }
    let!(:widgets) { create_list(:tag_widget, 3, page: page) }

    it "moves a widget and shifts the others" do
      a, b, c = widgets
      page.move_widget(c, 0)
      expect(page.widgets).to eq([ c, a, b ])
      page.move_widget(c, 1)
      expect(page.widgets).to eq([ a, c, b ])
    end

    it "keeps out of range positions within the page" do
      a, b, c = widgets
      page.move_widget(a, 99)
      expect(page.widgets).to eq([ b, c, a ])
      page.move_widget(a, -1)
      expect(page.widgets).to eq([ a, b, c ])
    end
  end

  it "is destroyed with its user, along with its widgets" do
    create(:tag_widget, page: create(:page, user: user))
    expect { user.destroy! }.to change(Page, :count).by(-1).and change(Widget, :count).by(-1)
  end
end
