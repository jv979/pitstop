module ChatsHelper
  MESES = %w[jan fev mar abr mai jun jul ago set out nov dez].freeze

  # 555 => "9H15"
  def horas(minutos)
    return "—" if minutos.blank? || minutos.zero?

    format("%dH%02d", minutos / 60, minutos % 60)
  end

  # 30/11 => "30 nov"
  def data_curta(data)
    "#{data.day} #{MESES[data.month - 1]}"
  end

  # Sem layover ainda = a IA não respondeu
  def status_escala(layover)
    if layover.nil?
      { texto: "Aguardando", classe: "apagado" }
    elsif layover.itinerary_minutes.to_i.positive?
      { texto: "Saída possível", classe: "verde" }
    else
      { texto: "Permanecer no aeroporto", classe: "vermelho" }
    end
  end

  # Parte do tempo entre voos que dá para passar na cidade
  def porcentagem_cidade(layover)
    return 0 if layover.nil? || layover.layover_minutes.to_i.zero?

    (100.0 * layover.itinerary_minutes.to_i / layover.layover_minutes).round
  end
end
