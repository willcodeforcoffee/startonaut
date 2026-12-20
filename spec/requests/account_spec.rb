require 'rails_helper'

RSpec.describe "Accounts", type: :request do
  context "when not logged in" do
    describe "GET" do
      it "returns HTTP 302 FOUND" do
        get "/account"
        expect(response).to have_http_status(:found)
      end
    end

    describe "PATCH" do
      it "redirects to sign in" do
        patch "/account", params: { user: { timezone: "America/New_York" } }
        expect(response).to redirect_to(new_session_path)
      end
    end
  end

  context "when logged in" do
    let(:authentication_user) { FactoryBot.create(:user) }
    before(:each) do
      sign_in_as(authentication_user)
    end

    describe "GET" do
      it "returns HTTP 200 OK" do
        get "/account"
        expect(response).to have_http_status(:ok)
      end

      it "shows the user's current time zone" do
        get "/account"
        expect(response.body).to include('<option selected="selected" value="UTC">UTC</option>')
      end
    end

    describe "PATCH" do
      it "updates the user's time zone" do
        patch "/account", params: { user: { timezone: "America/New_York" } }
        expect(authentication_user.reload.timezone).to eq("America/New_York")
        expect(response).to redirect_to(account_index_path)
      end

      it "rejects an unknown time zone" do
        patch "/account", params: { user: { timezone: "Not/AZone" } }
        expect(authentication_user.reload.timezone).to eq("UTC")
        expect(response).to have_http_status(:unprocessable_content)
      end
    end
  end
end
