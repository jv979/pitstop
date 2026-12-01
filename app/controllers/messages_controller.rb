class MessagesController < ApplicationController
  def create
    @chat = current_user.chats.find(params[:chat_id])

    @message = Message.new(message_params)
    @message.role = "user"
    @message.chat = @chat

    if @message.save
      @chat.responder
      redirect_to chat_path(@chat, anchor: "nova-mensagem")
    else
      @layover = @chat.layover
      @messages = @chat.messages.order(:created_at)
      render "chats/show", status: :unprocessable_entity
    end
  end

  private

  def message_params
    params.require(:message).permit(:content)
  end
end
