class Message < ApplicationRecord
  MAX_USER_MESSAGES = 20

  belongs_to :chat

  validates :role, inclusion: { in: %w[user assistant] }
  # A resposta da IA nasce vazia e vai sendo preenchida
  validates :content, presence: { message: "Escreva uma mensagem antes de enviar." }, if: -> { role == "user" }
  validate :user_message_limit, on: :create, if: -> { role == "user" }

  after_create_commit :broadcast_append_to_chat

  # Troca a mensagem na tela pelo conteúdo mais novo
  def broadcast_replace_to_chat
    broadcast_replace_to chat, partial: "messages/message", locals: { message: self }
  end

  private

  # Mensagem nova entra na conversa de quem está com a escala aberta
  def broadcast_append_to_chat
    broadcast_append_to chat, target: "messages", partial: "messages/message", locals: { message: self }
  end

  # Cada mensagem manda a conversa inteira para a IA: o limite segura o gasto de tokens
  def user_message_limit
    if chat.messages.where(role: "user").count >= MAX_USER_MESSAGES
      errors.add(:content, "Você atingiu o limite de mensagens desta escala. Crie uma nova para continuar.")
    end
  end
end
