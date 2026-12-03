require "open-uri"

# Busca a posição e a foto dos lugares na Wikipedia
class WikipediaService
  NAO_E_FOTO = /(?<![a-z])(map|mapa|locator|flag|bandeira|logo|coat|brasao)(?![a-z])/i

  def initialize(titulos = [])
    @titulos = titulos.compact.uniq
  end

  # Todos os lugares com duas consultas. Devolve { "Dam Square" => { posicao: [52.37, 4.89], foto: { photo: "https://...", author: "..." } } }
  def call
    return {} if @titulos.empty?

    dados = buscar("en.wikipedia.org", titles: @titulos.join("|"), redirects: 1, prop: "pageimages|coordinates",
                                       piprop: "name", pilimit: 50, colimit: 50)
    paginas = dados["pages"].index_by { |pagina| pagina["title"] }
    fotos = buscar_fotos(paginas.values.filter_map { |pagina| pagina["pageimage"] })

    @titulos.to_h do |titulo|
      pagina = paginas[titulo_final(titulo, dados)] || {}
      coordenada = pagina["coordinates"]&.first
      foto = fotos[pagina["pageimage"]&.tr("_", " ")]
      [titulo, { posicao: coordenada && [coordenada["lat"], coordenada["lon"]], foto: foto }]
    end
  end

  # Procura pelo nome. A página precisa ter foto, uma palavra do nome no título e ficar a menos de 2 km
  def foto_perto(nome, cidade, posicao)
    dados = buscar("pt.wikipedia.org", generator: "search", gsrsearch: "#{nome} #{cidade}", gsrlimit: 5,
                                       prop: "pageimages|coordinates", piprop: "name", pilimit: 5, colimit: 5)
    paginas = (dados || {}).fetch("pages", []).sort_by { |pagina| pagina["index"] }
    pagina = paginas.find do |candidata|
      coordenada = candidata["coordinates"]&.first
      foto?(candidata["pageimage"]) && coordenada && palavras(nome).intersect?(palavras(candidata["title"])) &&
        Geocoder::Calculations.distance_between([coordenada["lat"], coordenada["lon"]], posicao) < 2
    end
    buscar_fotos([pagina["pageimage"]]).values.first if pagina
  rescue StandardError => e
    Rails.logger.error("Foto não encontrada: #{e.message}")
    nil
  end

  private

  # Se a Wikipedia recusar por excesso de consultas, espera o que ela pedir e tenta mais uma vez
  def buscar(site, parametros)
    tentativas ||= 0
    query = parametros.merge(action: "query", format: "json", formatversion: 2).to_query
    resposta = URI.parse("https://#{site}/w/api.php?#{query}")
                  .open("User-Agent" => "assistente-de-escalas", open_timeout: 5, read_timeout: 5)
    JSON.parse(resposta.read)["query"]
  rescue OpenURI::HTTPError => e
    tentativas += 1
    raise if tentativas > 1

    sleep e.io.meta["retry-after"].to_i.clamp(5, 60)
    retry
  end

  # "Schiphol Airport" => "Amsterdam Airport Schiphol"
  def titulo_final(titulo, dados)
    trocas = dados.values_at("normalized", "redirects").compact.flatten
    trocas.each { |troca| titulo = troca["to"] if troca["from"] == titulo }
    titulo
  end

  # "Praça do Comércio" => ["praca", "comercio"]
  def palavras(texto)
    texto.parameterize.split("-").select { |palavra| palavra.size > 3 }
  end

  def foto?(arquivo)
    arquivo.to_s.match?(/\.(jpe?g|png)\z/i) && !arquivo.match?(NAO_E_FOTO)
  end

  # Só fotos do Wikimedia Commons, que podem ser usadas com crédito
  def buscar_fotos(arquivos)
    arquivos = arquivos.select { |arquivo| foto?(arquivo) }
    return {} if arquivos.empty?

    dados = buscar("commons.wikimedia.org", titles: arquivos.map { |arquivo| "File:#{arquivo}" }.join("|"),
                                            prop: "imageinfo", iiprop: "url|extmetadata", iiurlwidth: 500)
    dados["pages"].select { |pagina| pagina["imageinfo"] }.to_h do |pagina|
      [pagina["title"].delete_prefix("File:"), foto(pagina["imageinfo"].first)]
    end
  rescue StandardError => e
    # Sem as fotos, o mapa ainda vale
    Rails.logger.error("Fotos não encontradas: #{e.message}")
    {}
  end

  def foto(info)
    creditos = info["extmetadata"] || {}
    {
      photo: info["thumburl"],
      photo_page: info["descriptionurl"],
      author: Nokogiri::HTML.fragment(creditos.dig("Artist", "value").to_s).text.squish.truncate(80),
      license: creditos.dig("LicenseShortName", "value"),
      license_url: creditos.dig("LicenseUrl", "value")
    }
  end
end
