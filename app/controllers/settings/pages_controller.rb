class Settings::PagesController < ApplicationController
  before_action :set_page, only: %i[ edit update destroy ]

  def index
    @pages = Current.user.pages.order(:name)
  end

  def new
    @page = Current.user.pages.new
  end

  def edit
  end

  def create
    @page = Current.user.pages.new(page_params)

    if @page.save
      redirect_to edit_settings_page_path(@page), notice: "Page was successfully created. Now add some widgets."
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @page.update(page_params)
      redirect_to edit_settings_page_path(@page), notice: "Page was successfully updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @page.destroy!
    redirect_to settings_pages_path, status: :see_other, notice: "Page was successfully deleted."
  end

  private

  def set_page
    @page = Current.user.pages.find(params.expect(:id))
  end

  def page_params
    params.expect(page: [ :name, :segment, :home ])
  end
end
