require 'rails_helper'

RSpec.describe "Settings", type: :request do
  let(:authentication_user) { FactoryBot.create(:user) }

  before(:each) do
    sign_in_as(authentication_user)
  end

  describe "GET /settings" do
    it "returns http success" do
      get "/settings"
      expect(response).to have_http_status(:success)
      expect(response.body).to include('<option selected="selected" value="UTC">UTC</option>')
    end
  end

  describe "PATCH /settings" do
    it "updates the user's time zone" do
      patch "/settings", params: { user: { timezone: "America/New_York" } }
      expect(authentication_user.reload.timezone).to eq("America/New_York")
      expect(response).to redirect_to(settings_path)
    end

    it "rejects an unknown time zone" do
      patch "/settings", params: { user: { timezone: "Not/AZone" } }
      expect(authentication_user.reload.timezone).to eq("UTC")
      expect(response).to have_http_status(:unprocessable_content)
    end
  end
end
