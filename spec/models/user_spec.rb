require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'validations' do
    it "should be valid for default factorybot" do
      user = FactoryBot.build(:user)
      expect(user).to be_valid
    end

    it "should validate presence of email_address" do
      user = FactoryBot.build(:user, email_address: nil)
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("can't be blank")
    end

    it "should validate uniqueness of email_address" do
      existing_user = FactoryBot.create(:user)
      user = FactoryBot.build(:user, email_address: existing_user.email_address)
      expect(user).not_to be_valid
      expect(user.errors[:email_address]).to include("has already been taken")
    end

    it "should normalize email_address" do
      user = FactoryBot.build(:user, email_address: "TEST@EXAMPLE.COM")
      expect(user.email_address).to eq("test@example.com")
    end

    it "should default the timezone to UTC" do
      expect(FactoryBot.build(:user).timezone).to eq("UTC")
    end

    it "should validate the timezone is a known time zone" do
      user = FactoryBot.build(:user, timezone: "Not/AZone")
      expect(user).not_to be_valid
      expect(user.errors[:timezone]).to be_present
    end

    it "should accept a known time zone" do
      user = FactoryBot.build(:user, timezone: "America/New_York")
      expect(user).to be_valid
    end
  end

  describe "#time_zone" do
    it "returns the time zone matching the user's timezone" do
      user = FactoryBot.build(:user, timezone: "America/New_York")
      expect(user.time_zone).to eq(ActiveSupport::TimeZone["America/New_York"])
    end

    it "falls back to the app default for an unknown time zone" do
      user = FactoryBot.build(:user, timezone: "Not/AZone")
      expect(user.time_zone).to eq(Time.zone)
    end
  end

  describe "#todays_tag_name" do
    it "returns the current day in the user's time zone" do
      user = FactoryBot.build(:user, timezone: "UTC")
      travel_to Time.utc(2026, 12, 6, 23, 30) do
        expect(user.todays_tag_name).to eq("sunday")
      end
    end

    it "uses the user's time zone rather than the server's" do
      user = FactoryBot.build(:user, timezone: "Pacific/Kiritimati")
      travel_to Time.utc(2026, 12, 6, 23, 30) do
        expect(user.todays_tag_name).to eq("monday")
      end
    end
  end
end
