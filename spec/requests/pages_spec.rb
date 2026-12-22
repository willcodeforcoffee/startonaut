require 'rails_helper'

RSpec.describe "Pages", type: :request do
  let(:authentication_user) { FactoryBot.create(:user) }
  before(:each) do
    sign_in_as(authentication_user)
  end

  describe "GET /index (/pages/index)" do
    it "returns http success" do
      get "/pages"
      expect(response).to have_http_status(:success)
    end

    context "with a user time zone" do
      it "uses the day of the user's time zone for the today tag" do
        authentication_user.update!(timezone: "Pacific/Kiritimati")

        travel_to Time.utc(2026, 12, 6, 23, 30) do
          today_tag = authentication_user.todays_tag_name
          expect(today_tag).to eq("monday")

          tag = authentication_user.tags.find_or_create_by!(name: today_tag)
          bookmark = FactoryBot.create(:bookmark, user: authentication_user, title: "Kiritimati Bookmark")
          bookmark.tags << tag

          get "/pages"

          expect(response.body).to include("##{today_tag}")
          expect(response.body).to include("Kiritimati Bookmark")
        end
      end
    end

    context "with a q search parameter" do
      let!(:matching_bookmark) { FactoryBot.create(:bookmark, user: authentication_user, title: "Ruby on Rails Guides", url: "https://rubyonrails.org") }
      let!(:other_bookmark) { FactoryBot.create(:bookmark, user: authentication_user, title: "Elixir Docs", url: "https://elixir-lang.org") }

      it "returns http success" do
        get "/pages", params: { q: "ruby" }
        expect(response).to have_http_status(:success)
      end

      it "only shows bookmarks matching the search query" do
        get "/pages", params: { q: "ruby" }
        expect(response.body).to include(matching_bookmark.title)
        expect(response.body).not_to include(other_bookmark.title)
      end

      it "returns no bookmarks when nothing matches" do
        get "/pages", params: { q: "nonexistent" }
        expect(response.body).not_to include(matching_bookmark.title)
        expect(response.body).not_to include(other_bookmark.title)
      end
    end
  end

  describe "GET /pages/:segment" do
    let(:page) { FactoryBot.create(:page, user: authentication_user, name: "Work") }

    it "shows the bookmarks of its widgets in order" do
      travel_to Time.utc(2026, 12, 7, 12) do
        sign_in_as(authentication_user)
        widget = FactoryBot.create(:tag_widget, page: page)
        FactoryBot.create(:today_widget, page: page)
        FactoryBot.create(:bookmark, user: authentication_user, title: "Tagged Bookmark", tags: [ widget.tag ])

        get "/pages/work"

        expect(response.body).to include("<title>Work</title>", "Tagged Bookmark")
        expect(response.body.index("##{widget.tag.name}</h2>")).to be < response.body.index("#monday</h2>")
      end
    end

    it "titles a widget with its combined tags" do
      widget = FactoryBot.create(:tag_widget, page: page)
      extra = FactoryBot.create(:tag, user: authentication_user, name: "extra")
      widget.widget_tags.create!(operator: "nor", tag: extra)

      get "/pages/work"
      expect(response.body).to include("##{widget.tag.name} NOR #extra</h2>")
    end

    it "responds with 404 for an unknown segment or another user's page" do
      FactoryBot.create(:page, user: FactoryBot.create(:user, :with_faker_email), name: "Secret")

      get "/pages/unknown"
      expect(response).to have_http_status(:not_found)
      get "/pages/secret"
      expect(response).to have_http_status(:not_found)
    end

    it "is linked in the navbar" do
      page
      get "/pages"
      expect(response.body).to include('href="/pages/work"')
    end
  end

  describe "GET /" do
    it "redirects to the Start Page without a home page" do
      get "/"
      expect(response).to redirect_to(pages_path)
    end

    it "redirects to the user's home page" do
      FactoryBot.create(:page, user: authentication_user, name: "Work", home: true)
      get "/"
      expect(response).to redirect_to("/pages/work")
    end
  end

  describe "POST /pages/search" do
    it "redirects to the pages index with the q parameter" do
      post "/pages/search", params: { q: "ruby" }
      expect(response).to redirect_to(pages_path(q: "ruby"))
    end

    it "redirects to the pages index without a q parameter when none is given" do
      post "/pages/search"
      expect(response).to redirect_to(pages_path(q: nil))
    end
  end
end
