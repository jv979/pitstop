class Layover < ApplicationRecord
  belongs_to :chat

  validates :airport, presence: true

  # Onde fica o aeroporto. Se a Wikipedia não souber, pergunta para o OpenStreetMap
  def salvar_posicao(lugar)
    posicao = lugar&.dig(:posicao) || Geocoder.search("#{airport} airport").first&.coordinates
    update(latitude: posicao&.first, longitude: posicao&.last)
  end

  def posicao
    [latitude, longitude] if latitude && longitude
  end
end
