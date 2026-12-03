class Message < ApplicationRecord
  MAX_USER_MESSAGES = 20

  belongs_to :chat
  has_many :stops, -> { order(:id) }, dependent: :destroy

  validates :role, inclusion: { in: %w[user assistant] }
  # A resposta da IA nasce vazia e vai sendo preenchida
  validates :content, presence: { message: "Escreva uma mensagem antes de enviar." }, if: -> { role == "user" }
  validate :user_message_limit, on: :create, if: -> { role == "user" }

  after_create_commit :broadcast_append_to_chat

  # Troca a mensagem na tela pelo conteúdo mais novo
  def broadcast_replace_to_chat
    broadcast_replace_to chat, partial: "messages/message", locals: { message: self }
  end

  # As linhas da tabela do roteiro: [["09:40", "**Praça Dam**: o coração do centro."], ...]
  def linhas_do_roteiro
    content.to_s.scan(/^\|\s*\**(\d{1,2}:\d{2})\**\s*\|\s*(.+?)\s*\|\s*$/)
  end

  # O texto que vem antes da tabela
  def texto_sem_tabela
    content.lines.reject { |linha| linha.start_with?("|") }.join
  end

  # Troca a tabela pelo mapa com as fotos. Se algo falhar, a tabela continua na tela
  def montar_mapa(paginas, pagina_do_aeroporto)
    paradas = linhas_do_roteiro[0...-1] # a última linha é a volta
    return if paradas.blank? || paginas.blank?

    lugares = WikipediaService.new(paginas.values + [pagina_do_aeroporto]).call
    chat.layover.salvar_posicao(lugares[pagina_do_aeroporto])

    novas = paradas.map do |hora, texto|
      stops.build(time: hora, name: texto[/\*\*(.+?)\*\*/, 1] || texto, description: texto[/\*\*:?\s*([^*]+)\z/, 1])
           .preencher(lugares[paginas[hora]], chat)
    end
    return if novas.none?(&:latitude)

    novas.each(&:save!)
    broadcast_replace_to_chat
  rescue StandardError => e
    Rails.logger.error("Mapa não montado: #{e.message}")
    stops.reset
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
