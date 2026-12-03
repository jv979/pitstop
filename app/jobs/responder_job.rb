class ResponderJob < ApplicationJob
  queue_as :default

  # Pede a resposta para a IA sem prender a página
  def perform(assistant_message)
    assistant_message.chat.responder(assistant_message)
  end
end
