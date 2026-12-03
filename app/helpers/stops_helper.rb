module StopsHelper
  SETAS = { "N" => "↑", "NE" => "↗", "E" => "→", "SE" => "↘", "S" => "↓", "SW" => "↙", "W" => "←", "NW" => "↖" }.freeze

  # "↙ Aeroporto · 11 km": para que lado e a que distância em linha reta fica o aeroporto
  def placa_do_aeroporto(stops, layover)
    centro = stops.find(&:latitude)
    return if layover&.posicao.nil? || centro.nil?

    pontos = [[centro.latitude, centro.longitude], layover.posicao]
    angulo = Geocoder::Calculations.bearing_between(*pontos)
    lado = Geocoder::Calculations.compass_point(angulo, SETAS.keys)
    "#{SETAS[lado]} Aeroporto · #{Geocoder::Calculations.distance_between(*pontos).round} km"
  end

  # Os pontos que o mapa desenha
  def pontos_do_mapa(stops)
    stops.select(&:latitude).map { |stop| { hora: stop.time, nome: stop.name, lugar: [stop.longitude, stop.latitude] } }
  end

  def link_seguro(texto, url)
    url.to_s.start_with?("https://", "http://") ? link_to(texto, url, target: "_blank", rel: "noopener") : texto
  end
end
