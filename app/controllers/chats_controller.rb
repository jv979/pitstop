class ChatsController < ApplicationController
  # Cada pessoa só vê as próprias escalas
  def index
    @chats = current_user.chats.includes(:layover).order(created_at: :desc)
  end

  def show
    @chat = current_user.chats.find(params[:id])
    @layover = @chat.layover
    @messages = @chat.messages.order(:created_at)
  end
end
