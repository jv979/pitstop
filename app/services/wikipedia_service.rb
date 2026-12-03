require "open-uri"

# Busca a posição e a foto dos lugares na Wikipedia
class WikipediaService
  # Com um contato, a Wikipedia aceita bem mais consultas por minuto
  USER_AGENT = "PitStop/1.0 (https://pitstop-jv979-2216b02d7e39.herokuapp.com/)"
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

  # Procura uma foto do lugar, depois da região e, se não achar, de uma atração por perto. Não repete as já usadas
  def foto_de(nome, cidade, posicao, aeroporto, usadas)
    foto = foto_do_lugar(nome, cidade, posicao, usadas) || foto_por_perto(nome, posicao, 2, usadas) if posicao
    foto ||= foto_por_perto("tourist attraction", posicao, 5, usadas) if posicao
    foto ||= foto_por_perto("tourist attraction", aeroporto, 40, usadas) if aeroporto
    foto
  end

  private

  def foto_do_lugar(nome, cidade, posicao, usadas)
    paginas = pesquisar("pt.wikipedia.org", "#{nome} #{cidade}").select do |pagina|
      pagina["coordinates"] ? perto?(pagina, nome, posicao) : mesmo_nome?(pagina, nome, cidade)
    end
    escolher(paginas, usadas)
  end

  # Páginas que falam do assunto e ficam a até tantos km da posição
  def foto_por_perto(assunto, posicao, distancia, usadas)
    paginas = pesquisar("en.wikipedia.org", "nearcoord:#{distancia}km,#{posicao.join(',')} #{assunto}")
    escolher(paginas.reject { |pagina| pagina["title"].match?(/station|metro/i) }, usadas)
  end

  def pesquisar(site, texto)
    dados = buscar(site, generator: "search", gsrsearch: texto, gsrlimit: 10,
                         prop: "pageimages|coordinates", piprop: "name", pilimit: 10, colimit: 10)
    (dados || {}).fetch("pages", []).sort_by { |pagina| pagina["index"] }
  rescue StandardError => e
    Rails.logger.error("Foto não encontrada: #{e.message}")
    []
  end

  # A primeira foto que ainda não está no roteiro
  def escolher(paginas, usadas)
    arquivos = paginas.filter_map { |pagina| pagina["pageimage"] }
    fotos = buscar_fotos(arquivos)
    arquivos.filter_map { |arquivo| fotos[arquivo.tr("_", " ")] }.find { |foto| usadas.exclude?(foto[:photo_page]) }
  end

  def buscar(site, parametros)
    query = parametros.merge(action: "query", format: "json", formatversion: 2).to_query
    url = "https://#{site}/w/api.php?#{query}"

    # A mesma consulta não é repetida no mesmo dia
    Rails.cache.fetch(url, expires_in: 1.day) do
      resposta = URI.parse(url).open("User-Agent" => USER_AGENT, open_timeout: 5, read_timeout: 5)
      JSON.parse(resposta.read)["query"]
    end
  end

  # "Schiphol Airport" => "Amsterdam Airport Schiphol"
  def titulo_final(titulo, dados)
    trocas = dados.values_at("normalized", "redirects").compact.flatten
    trocas.each { |troca| titulo = troca["to"] if troca["from"] == titulo }
    titulo
  end

  # Página com posição: a menos de 2 km e com uma palavra do nome no título
  def perto?(pagina, nome, posicao)
    coordenada = pagina["coordinates"].first
    palavras(nome).intersect?(palavras(pagina["title"])) &&
      Geocoder::Calculations.distance_between([coordenada["lat"], coordenada["lon"]], posicao) < 2
  end

  # Página sem posição: "Bela Vista (bairro de São Paulo)", ou o nome exato no primeiro resultado
  def mesmo_nome?(pagina, nome, cidade)
    titulo, detalhe = pagina["title"].split(" (", 2)
    return false unless titulo.parameterize == nome.parameterize

    detalhe ? detalhe.parameterize.include?(cidade.parameterize) : pagina["index"] == 1
  end

  # "Praça do Comércio" => ["praca", "comercio"]
  def palavras(texto)
    texto.parameterize.split("-").select { |palavra| palavra.size > 3 }
  end

  # Só JPG: na Wikipedia, PNG e SVG costumam ser mapa, desenho ou logo
  def foto?(arquivo)
    arquivo.to_s.match?(/\.jpe?g\z/i) && !arquivo.match?(NAO_E_FOTO)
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
