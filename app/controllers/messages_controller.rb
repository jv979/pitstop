class MessagesController < ApplicationController
  def create
    @chat = current_user.chats.find(params[:chat_id])

    @message = Message.new(message_params)
    @message.role = "user"
    @message.chat = @chat

    if @message.save
      @assistant_message = @chat.messages.create(role: "assistant", content: "")
      ResponderJob.perform_later(@assistant_message)

      respond_to do |format|
        format.turbo_stream # app/views/messages/create.turbo_stream.erb
        format.html { redirect_to chat_path(@chat, anchor: "nova-mensagem") }
      end
    else
      @layover = @chat.layover
      @messages = @chat.messages.order(:created_at)

      respond_to do |format|
        format.turbo_stream do
          render turbo_stream: turbo_stream.update("nova-mensagem", partial: "messages/form",
                                                                    locals: { chat: @chat, message: @message })
        end
        format.html { render "chats/show", status: :unprocessable_entity }
      end
    end
  end

  private

  def message_params
    params.require(:message).permit(:content)
  end
end
