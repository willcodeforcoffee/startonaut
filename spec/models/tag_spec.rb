require 'rails_helper'

RSpec.describe Tag, type: :model do
  context "validation" do
    it "should be valid for default from FactoryBot" do
      tag = build(:tag)
      expect(tag).to be_valid
    end

    it "should validate the presence of name" do
      tag = build(:tag, name: nil)
      expect(tag).not_to be_valid
      expect(tag.errors[:name]).to include("can't be blank")
    end

    it "should validate the presence of user" do
      tag = build(:tag, user: nil)
      expect(tag).not_to be_valid
      expect(tag.errors[:user]).to include("must exist")
    end
  end

  context "normalization" do
    it "downcases the name" do
      tag = Tag.new(name: "TEST")
      expect(tag.name).to eq("test")
    end
  end

  describe "today's tag" do
    # Sunday in UTC, already Monday in Kiritimati (UTC+14)
    around { |example| travel_to(Time.utc(2026, 12, 6, 23, 30)) { example.run } }

    let(:user) { create(:user, timezone: "Pacific/Kiritimati") }

    it "defaults to UTC when there is no current user" do
      expect(Tag.todays_name).to eq("sunday")
    end

    it "uses the current user's time zone" do
      Current.session = user.sessions.create!
      expect(Tag.todays_name).to eq("monday")
      expect(user.tags.today_tag.pluck(:name)).to eq([ "monday" ])
    end

    it "accepts an explicit time zone" do
      zone = ActiveSupport::TimeZone["America/New_York"]
      expect(Tag.todays_name(zone)).to eq("sunday")
      expect(user.tags.today_tag(user.time_zone).pluck(:name)).to eq([ "monday" ])
    end
  end
end
