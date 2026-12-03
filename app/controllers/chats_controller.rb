class ChatsController < ApplicationController
  # Cada pessoa só vê as próprias escalas
  def index
    @chats = current_user.chats.includes(:layover).order(created_at: :desc)
  end

  def show
    @chat = current_user.chats.find(params[:id])
    @layover = @chat.layover
    @messages = @chat.messages.order(:created_at)
    @message = Message.new
  end

  def new
    @message = Message.new
  end

  # A escala nasce com a primeira mensagem de quem escreveu.
  def create
    @chat = Chat.new
    @chat.user = current_user

    @message = Message.new(message_params)
    @message.role = "user"
    @message.chat = @chat

    if @message.save
      @assistant_message = @chat.messages.create(role: "assistant", content: "")
      ResponderJob.perform_later(@assistant_message)
      redirect_to chat_path(@chat, anchor: "nova-mensagem")
    else
      render :new, status: :unprocessable_entity
    end
  end

  def destroy
    @chat = current_user.chats.find(params[:id])
    @chat.destroy
    redirect_to chats_path, notice: "Escala excluída.", status: :see_other
  end

  private

  def message_params
    params.require(:message).permit(:content)
  end
end
