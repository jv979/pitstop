module ApplicationHelper
  SETA_EXTERNA = '<i class="fa-solid fa-arrow-up-right-from-square seta-externa" aria-hidden="true"></i>' \
                 '<span class="visually-hidden"> (abre em nova janela)</span>'.freeze

  # Links para fora do PitStop sempre abrem em nova janela, com a setinha
  def render_markdown(text)
    html = Kramdown::Document.new(text, input: "GFM", syntax_highlighter: "rouge").to_html
    pagina = Nokogiri::HTML::DocumentFragment.parse(html)
    pagina.css("a[href^='http']").each do |link|
      link["target"] = "_blank"
      link["rel"] = "noopener"
      link.add_child(SETA_EXTERNA)
    end
    pagina.to_html
  end

  def link_externo(texto, url)
    link_to(url, target: "_blank", rel: "noopener") { safe_join([texto, raw(SETA_EXTERNA)]) }
  end
end
