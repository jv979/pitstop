class PagesController < ApplicationController
  skip_before_action :authenticate_user!, only: :home

  def home
    if user_signed_in?
      @chats = current_user.chats.includes(:layover).order(created_at: :desc).limit(3)
    end
  end
end
