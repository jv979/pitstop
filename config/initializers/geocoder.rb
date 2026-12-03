# Busca de endereços no OpenStreetMap (Nominatim): grátis e sem chave
Geocoder.configure(
  lookup: :nominatim,
  timeout: 5,
  units: :km,
  http_headers: { "User-Agent" => "assistente-de-escalas" }
)
