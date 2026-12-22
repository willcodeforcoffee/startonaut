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

  it "adds a widget of the type chosen in the editor, starting on the first tag" do
    tag
    create(:tag, user: user, name: "aaa")
    get edit_settings_page_path(page)
    html = Nokogiri::HTML(response.body)
    expect(html.css("#new_widget_type option").map { [ it.text, it[:value] ] })
      .to eq([ [ "Tag widget", "TagWidget" ], [ "Today widget", "TodayWidget" ], [ "Feed widget", "FeedWidget" ] ])
    expect(html.css("input[type=submit][value^='Add']").map { it[:value] }).to eq([ "Add widget" ])

    post widgets_path, params: { widget: { type: "FeedWidget" } }
    widget = page.widgets.sole
    expect([ widget.class, widget.tag.name, widget.per_page ]).to eq([ FeedWidget, "aaa", 10 ])

    follow_redirect!
    expect(Nokogiri::HTML(response.body).at_css("##{ActionView::RecordIdentifier.dom_id(widget, :tag_id)}")[:autofocus]).to be_present
  end

  it "offers only widgets without a tag when the user has no tags" do
    user.tags.destroy_all
    get edit_settings_page_path(page)
    expect(Nokogiri::HTML(response.body).css("#new_widget_type option").map(&:text)).to eq([ "Today widget" ])
  end

  it "adds a feed widget with a number of articles per page" do
    post widgets_path, params: { widget: { type: "FeedWidget", tag_id: tag.id, per_page: 5 } }

    widget = page.widgets.sole
    expect(widget).to be_a(FeedWidget)
    expect([ widget.tag, widget.per_page ]).to eq([ tag, 5 ])

    get edit_settings_page_path(page)
    expect(response.body).to include(%(value="5"))
  end

  it "changes the articles per page of a feed widget" do
    widget = create(:feed_widget, page: page)
    patch "#{widgets_path}/#{widget.id}", params: { widget: { tag_id: tag.id, per_page: 20 } }
    expect([ widget.reload.tag, widget.per_page ]).to eq([ tag, 20 ])

    patch "#{widgets_path}/#{widget.id}", params: { widget: { per_page: 500 } }
    follow_redirect!
    expect(response.body).to include("Articles per page must be in 1..50")
    expect(widget.reload.per_page).to eq(20)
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

  it "gives each widget's settings a Save button with a modified indicator" do
    create(:tag_widget, page: page)
    create(:feed_widget, page: page)
    create(:today_widget, page: page)
    get edit_settings_page_path(page)

    forms = Nokogiri::HTML(response.body).css("form[data-controller='modified-form']")
    expect(forms.size).to eq(3)
    forms.each do |form|
      expect(form.at_css("input[type=submit][data-modified-form-target='submit']")[:value]).to eq("Save")
      expect(form.at_css("[data-modified-form-target='indicator'][role=status]")).to be_present
    end
    expect(response.body).not_to include("Change tag")
  end

  it "changes the tag of a widget" do
    widget = create(:tag_widget, page: page)
    patch "#{widgets_path}/#{widget.id}", params: { widget: { tag_id: tag.id } }
    expect(widget.reload.tag).to eq(tag)
  end

  it "adds, changes and removes extra tags" do
    widget = create(:tag_widget, page: page)
    other = create(:tag, user: user, name: "other")
    patch "#{widgets_path}/#{widget.id}", params: { widget: { widget_tags_attributes: {
      "1" => { operator: "or", tag_id: tag.id }, "2" => { operator: "xor", tag_id: other.id }
    } } }
    expect(widget.reload.widget_tags.map { [ it.operator, it.tag ] }).to eq([ [ "or", tag ], [ "xor", other ] ])

    get edit_settings_page_path(page)
    rows = Nokogiri::HTML(response.body).css("##{ActionView::RecordIdentifier.dom_id(widget)} [data-extra-tags-target='row']")
    expect(rows.size).to eq(3) # two saved rows and the template
    expect(rows.first.at_css("select option[selected]")[:value]).to eq("or")

    first, second = widget.widget_tags
    patch "#{widgets_path}/#{widget.id}", params: { widget: { widget_tags_attributes: {
      "0" => { id: first.id, operator: "nand", tag_id: other.id }, "1" => { id: second.id, _destroy: "1" }
    } } }
    expect(widget.reload.widget_tags.map { [ it.operator, it.tag ] }).to eq([ [ "nand", other ] ])
  end

  it "does not change another widget's extra tags" do
    other_widget = create(:tag_widget, page: create(:page, user: other_user))
    other_widget.widget_tags.create!(operator: "and", tag: other_widget.tag)
    widget = create(:tag_widget, page: page)

    patch "#{widgets_path}/#{widget.id}", params: { widget: { widget_tags_attributes: { "0" => { id: other_widget.widget_tags.first.id, _destroy: "1" } } } }
    expect(response).to have_http_status(:not_found)
    expect(other_widget.widget_tags.reload.size).to eq(1)
  end

  it "adds extra tags to a feed widget" do
    widget = create(:feed_widget, page: page)
    patch "#{widgets_path}/#{widget.id}", params: { widget: { per_page: 5, widget_tags_attributes: { "0" => { operator: "or", tag_id: tag.id } } } }
    expect([ widget.reload.per_page, widget.widget_tags.map(&:tag) ]).to eq([ 5, [ tag ] ])

    get edit_settings_page_path(page)
    expect(Nokogiri::HTML(response.body).css("##{ActionView::RecordIdentifier.dom_id(widget)} [data-extra-tags-target='row']").size).to eq(2)
  end

  it "adds extra tags to a today widget" do
    widget = create(:today_widget, page: page)
    patch "#{widgets_path}/#{widget.id}", params: { widget: { widget_tags_attributes: { "0" => { operator: "and", tag_id: tag.id } } } }
    expect(widget.reload.widget_tags.map(&:tag)).to eq([ tag ])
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
