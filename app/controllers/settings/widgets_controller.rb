# Edits the widgets of a page. Every action redirects back to the page editor, where the
# widgets are in a Turbo Frame, so only that part of the editor is refreshed.
class Settings::WidgetsController < ApplicationController
  before_action :set_page
  before_action :set_widget, only: %i[ update destroy move ]

  def create
    widget = @page.widgets.new(params.expect(widget: [ :type, :tag_id, :per_page ]))
    if widget.save
      # Put keyboard focus on the new widget's tag, which starts as the first one
      flash[:focus_widget] = { "id" => widget.id, "field" => "tag_id" } if widget.tagged?
    else
      flash[:alert] = widget.errors.full_messages.to_sentence
    end
    redirect_to_editor
  rescue ActiveRecord::SubclassNotFound
    head :unprocessable_content
  end

  def update
    @widget.assign_attributes(params.expect(widget: [ :tag_id, :per_page, widget_tags_attributes: [ [ :id, :operator, :tag_id, :_destroy ] ] ]))
    save_and_redirect @widget
  end

  def destroy
    @widget.destroy!
    redirect_to_editor
  end

  # Takes either a direction ("up" or "down", from the buttons) or a zero-based position (from dragging)
  def move
    index = @page.widgets.index(@widget)

    case params[:direction]
    when "up" then index -= 1
    when "down" then index += 1
    else index = params.expect(:position).to_i
    end

    @page.move_widget(@widget, index)
    # Keep keyboard focus on the button that was used
    flash[:focus_widget] = { "id" => @widget.id, "direction" => params[:direction] } if params[:direction]
    redirect_to_editor
  end

  private

  def set_page
    @page = Current.user.pages.find(params.expect(:page_id))
  end

  def set_widget
    @widget = @page.widgets.find(params.expect(:id))
  end

  def save_and_redirect(widget)
    flash[:alert] = widget.errors.full_messages.to_sentence unless widget.save
    redirect_to_editor
  end

  def redirect_to_editor
    redirect_to edit_settings_page_path(@page), status: :see_other
  end
end
