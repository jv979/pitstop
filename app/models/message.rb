class Message < ApplicationRecord
  MAX_USER_MESSAGES = 20

  belongs_to :chat
  has_many :stops, -> { order(:id) }, dependent: :destroy

  validates :role, inclusion: { in: %w[user assistant] }
  # A resposta da IA nasce vazia e vai sendo preenchida
  validates :content, presence: { message: "Escreva uma mensagem antes de enviar." }, if: -> { role == "user" }
  validate :user_message_limit, on: :create, if: -> { role == "user" }

  # Só enquanto a resposta chega: "montando" (o mapa ainda vem) e depois "ao-vivo" (aparece em ordem).
  # Não vai para o banco
  attr_accessor :etapa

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

  # Busca a posição e a foto das paradas. Se algo falhar, fica a tabela
  def montar_mapa(lugares, pagina_do_aeroporto)
    paradas = linhas_do_roteiro[0...-1] # a última linha é a volta
    return if paradas.blank? || lugares.blank?

    paginas = buscar_paginas(lugares.values.pluck("page") + [pagina_do_aeroporto])
    chat.layover.salvar_posicao(paginas[pagina_do_aeroporto])

    novas = paradas.map do |hora, texto|
      lugar = lugares[hora] || {}
      stops.build(time: hora, name: texto[/\*\*(.+?)\*\*/, 1] || texto, description: texto[/\*\*:?\s*([^*]+)\z/, 1])
           .preencher(paginas[lugar["page"]], lugar["name"], chat)
    end
    return stops.reset if novas.none?(&:latitude)

    novas.each(&:save!)
  rescue StandardError => e
    Rails.logger.error("Mapa não montado: #{e.message}")
    stops.reset
  end

  # Mostra o roteiro pronto: o mapa, ou a tabela se não deu para montar
  def mostrar_roteiro
    self.etapa = "ao-vivo"
    broadcast_replace_to_chat
  rescue StandardError => e
    Rails.logger.error("Roteiro não mostrado: #{e.message}")
  end

  private

  # A Wikipedia recusa muitas consultas seguidas: mostra a tabela, espera o que ela pedir e tenta mais uma vez
  def buscar_paginas(titulos)
    WikipediaService.new(titulos).call
  rescue OpenURI::HTTPError => e
    mostrar_roteiro
    sleep e.io.meta["retry-after"].to_i.clamp(5, 60)
    WikipediaService.new(titulos).call
  end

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
