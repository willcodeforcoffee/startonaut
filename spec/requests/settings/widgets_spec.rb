require 'rails_helper'

RSpec.describe "/settings/pages/:page_id/widgets", type: :request do
  let(:user) { create(:user) }
  let(:page) { create(:page, user: user) }
  let(:tag) { create(:tag, user: user) }
  let(:other_user) { create(:user, :with_faker_email) }
  let(:widgets_path) { "/settings/pages/#{page.id}/widgets" }

  before { sign_in_as(user) }

  it "adds a tag widget and a today widget" do
    post widgets_path, params: { widget: { type: "TagWidget", tag_id: tag.id } }
    expect(response).to redirect_to(edit_settings_page_path(page))
    post widgets_path, params: { widget: { type: "TodayWidget" } }

    expect(page.widgets.map(&:class)).to eq([ TagWidget, TodayWidget ])
    expect(page.widgets.first.tag).to eq(tag)

    get edit_settings_page_path(page)
    expect(response).to have_http_status(:success)
  end

  it "rejects unknown widget types" do
    [ "User", "Widget", "" ].each do |type|
      expect { post widgets_path, params: { widget: { type: type } } }.not_to change(Widget, :count)
    end
  end

  it "rejects another user's tag" do
    other_tag = create(:tag, user: other_user)
    post widgets_path, params: { widget: { type: "TagWidget", tag_id: other_tag.id } }
    follow_redirect!

    expect(response.body).to include("Tag must be one of your tags")
    expect(page.widgets).to be_empty
  end

  it "changes the tag of a widget" do
    widget = create(:tag_widget, page: page)
    patch "#{widgets_path}/#{widget.id}", params: { widget: { tag_id: tag.id } }
    expect(widget.reload.tag).to eq(tag)
  end

  it "removes a widget" do
    widget = create(:today_widget, page: page)
    delete "#{widgets_path}/#{widget.id}"
    expect(page.widgets).to be_empty
  end

  it "moves widgets by direction and by position" do
    a, b, c = create_list(:tag_widget, 3, page: page)

    patch "#{widgets_path}/#{b.id}/move", params: { direction: "up" }
    expect(page.widgets.reload).to eq([ b, a, c ])
    patch "#{widgets_path}/#{b.id}/move", params: { direction: "down" }
    expect(page.widgets.reload).to eq([ a, b, c ])
    patch "#{widgets_path}/#{a.id}/move", params: { position: 2 }
    expect(page.widgets.reload).to eq([ b, c, a ])
  end

  it "does not give access to another user's widgets" do
    widget = create(:today_widget, page: create(:page, user: other_user))

    delete "/settings/pages/#{widget.page_id}/widgets/#{widget.id}"
    expect(response).to have_http_status(:not_found)
    delete "#{widgets_path}/#{widget.id}"
    expect(response).to have_http_status(:not_found)
  end
end
