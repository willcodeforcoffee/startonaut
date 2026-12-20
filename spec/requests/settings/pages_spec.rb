require 'rails_helper'

RSpec.describe "/settings/pages", type: :request do
  let(:user) { create(:user) }
  let(:other_page) { create(:page, user: create(:user, :with_faker_email), name: "Secret") }

  before { sign_in_as(user) }

  it "requires authentication" do
    sign_out
    get "/settings/pages"
    expect(response).to redirect_to(new_session_path)
  end

  it "lists only the user's own pages" do
    create(:page, user: user, name: "Work")
    other_page

    get "/settings/pages"
    expect(response.body).to include("/pages/work")
    expect(response.body).not_to include("Secret")
  end

  it "renders the new form" do
    get "/settings/pages/new"
    expect(response).to have_http_status(:success)
  end

  it "creates a page with a default segment" do
    post "/settings/pages", params: { page: { name: "My Page", segment: "" } }

    page = user.pages.sole
    expect(page.segment).to eq("my_page")
    expect(response).to redirect_to(edit_settings_page_path(page))
  end

  it "shows errors for a duplicate name" do
    create(:page, user: user, name: "Work")
    post "/settings/pages", params: { page: { name: "Work", segment: "" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("has already been taken")
  end

  it "updates a page" do
    page = create(:page, user: user)
    patch "/settings/pages/#{page.id}", params: { page: { name: "Renamed", segment: "new", home: "1" } }

    expect(page.reload).to have_attributes(name: "Renamed", segment: "new", home: true)
  end

  it "re-renders the editor for an invalid update" do
    page = create(:page, user: user)
    patch "/settings/pages/#{page.id}", params: { page: { name: "", segment: "" } }

    expect(response).to have_http_status(:unprocessable_content)
    expect(response.body).to include("/pages/#{page.segment}")
  end

  it "deletes a page and its widgets" do
    widget = create(:today_widget, page: create(:page, user: user))
    delete "/settings/pages/#{widget.page_id}"

    expect(response).to redirect_to(settings_pages_path)
    expect(Widget.exists?(widget.id)).to be(false)
  end

  it "does not give access to another user's page" do
    get "/settings/pages/#{other_page.id}/edit"
    expect(response).to have_http_status(:not_found)
    patch "/settings/pages/#{other_page.id}", params: { page: { name: "Mine" } }
    expect(response).to have_http_status(:not_found)
    delete "/settings/pages/#{other_page.id}"
    expect(response).to have_http_status(:not_found)
  end
end
