class Chat < ApplicationRecord
  # Provisório: o João está escrevendo o system prompt de verdade
  SYSTEM_PROMPT = "Você é o PitStop, um assistente para quem tem uma escala longa num aeroporto. " \
                  "Diga se dá para sair do aeroporto e, se der, monte um roteiro curto com a hora de voltar. " \
                  "Responda em português."

  belongs_to :user

  has_many :messages, dependent: :destroy
  has_one :layover, dependent: :destroy

  # Manda a conversa inteira para a IA e salva a resposta
  def responder
    ruby_llm_chat = RubyLLM.chat
    ruby_llm_chat.with_instructions(SYSTEM_PROMPT)

    messages.order(:created_at).each do |message|
      ruby_llm_chat.add_message(role: message.role, content: message.content)
    end

    response = ruby_llm_chat.complete
    messages.create(role: "assistant", content: response.content)
  end
end
