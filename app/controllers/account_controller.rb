class AccountController < ApplicationController
  def index
    @user = Current.user
  end

  def update
    @user = Current.user

    if @user.update(account_params)
      redirect_to account_index_path, notice: "Account updated."
    else
      render :index, status: :unprocessable_content
    end
  end

  private

  def account_params
    params.expect(user: [ :timezone ])
  end
end
