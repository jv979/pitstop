# Uma parada do roteiro, com a posição no mapa e a foto
class Stop < ApplicationRecord
  DISTANCIA_MAXIMA = 100 # km do aeroporto; mais longe que isso é outro lugar com o mesmo nome

  belongs_to :message

  validates :time, :name, presence: true

  def preencher(lugar, chat)
    aeroporto = chat.layover.posicao
    # Fora do alcance, a foto da Wikipedia também é de outro lugar
    lugar = nil if lugar && longe?(lugar[:posicao], aeroporto)
    posicao = lugar&.dig(:posicao) || buscar_no_openstreetmap(chat.title)
    posicao = nil if longe?(posicao, aeroporto)

    self.latitude, self.longitude = posicao
    foto = lugar&.dig(:foto)
    foto ||= WikipediaService.new.foto_perto(name, chat.title, posicao) if posicao
    assign_attributes(foto) if foto
    self
  end

  private

  def longe?(posicao, aeroporto)
    return false if posicao.nil? || aeroporto.nil?

    Geocoder::Calculations.distance_between(posicao, aeroporto) > DISTANCIA_MAXIMA
  end

  def buscar_no_openstreetmap(cidade)
    sleep 1 # o OpenStreetMap aceita uma consulta por segundo
    Geocoder.search("#{name}, #{cidade}").first&.coordinates
  end
end
