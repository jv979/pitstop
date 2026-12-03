# Uma parada do roteiro, com a posição no mapa e a foto
class Stop < ApplicationRecord
  DISTANCIA_MAXIMA = 100 # km do aeroporto; mais longe que isso é outro lugar com o mesmo nome

  belongs_to :message

  validates :time, :name, presence: true

  # nome_no_mapa é o lugar principal da parada: "Almoço na região da Paulista" => "Bela Vista"
  def preencher(lugar, nome_no_mapa, chat)
    nome_no_mapa ||= name
    aeroporto = chat.layover.posicao
    # Fora do alcance, a foto da Wikipedia também é de outro lugar
    lugar = nil if lugar && longe?(lugar[:posicao], aeroporto)
    posicao = lugar&.dig(:posicao) || buscar_no_openstreetmap(nome_no_mapa, chat.title)
    posicao = nil if longe?(posicao, aeroporto)

    self.latitude, self.longitude = posicao
    usadas = message.stops.filter_map(&:photo_page)
    foto = lugar&.dig(:foto)
    foto = nil if foto && usadas.include?(foto[:photo_page])
    foto ||= WikipediaService.new.foto_de(nome_no_mapa, chat.title, posicao, aeroporto, usadas)
    assign_attributes(foto) if foto
    self
  end

  private

  def longe?(posicao, aeroporto)
    return false if posicao.nil? || aeroporto.nil?

    Geocoder::Calculations.distance_between(posicao, aeroporto) > DISTANCIA_MAXIMA
  end

  def buscar_no_openstreetmap(lugar, cidade)
    sleep 1 # o OpenStreetMap aceita uma consulta por segundo
    Geocoder.search("#{lugar}, #{cidade}").first&.coordinates
  end
end
