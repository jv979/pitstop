class Message < ApplicationRecord
  MAX_USER_MESSAGES = 20

  belongs_to :chat

  validates :role, inclusion: { in: %w[user assistant] }
  validates :content, presence: { message: "Escreva uma mensagem antes de enviar." }
  validate :user_message_limit, on: :create, if: -> { role == "user" }

  private

  # Cada mensagem manda a conversa inteira para a IA: o limite segura o gasto de tokens
  def user_message_limit
    if chat.messages.where(role: "user").count >= MAX_USER_MESSAGES
      errors.add(:content, "Você atingiu o limite de mensagens desta escala. Crie uma nova para continuar.")
    end
  end
end
