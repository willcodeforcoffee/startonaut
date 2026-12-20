class HomeController < ApplicationController
  allow_unauthenticated_access

  def index
    if authenticated?
      home_page = Current.user.home_page
      return redirect_to(home_page ? page_path(home_page.segment) : pages_path)
    end

    render :index
  end

  def theme
    raise ActionController::RoutingError.new("Not Found") unless Rails.env.development?
  end
end
