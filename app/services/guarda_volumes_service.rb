require "net/http"

# Pesquisa na web onde guardar a mala no aeroporto e devolve a resposta pronta para a conversa
class GuardaVolumesService
  PROMPT = <<~PROMPT
    Pesquise na web onde guardar a mala no aeroporto %<aeroporto>s, para quem vai sair durante uma conexão.
    Prefira o site oficial do aeroporto. Responda em português, como um amigo, sem título e sem lista:
    - no máximo 2 opções, só as que ficam antes da segurança, onde a pessoa passa ao sair para a cidade. Se houver mais, escolha as do desembarque;
    - uma frase para cada opção, com o nome em negrito e onde fica. Diga terminal, andar, horário e preço só se a página disser. Nunca comente o que a página não diz;
    - termine com "Confira no [site do aeroporto](link)." usando o link da página onde você leu.
    Só diga o que a página diz: nunca invente lugar, horário ou preço.
    Se não achar nada, diga numa frase que não encontrou guarda-volumes nesse aeroporto e sugira perguntar no balcão de informações.
  PROMPT

  def initialize(aeroporto)
    @aeroporto = aeroporto
  end

  def call
    # O mesmo aeroporto não é pesquisado de novo no mesmo dia
    Rails.cache.fetch("guarda-volumes/#{@aeroporto}", expires_in: 1.day) { pesquisar }
  end

  private

  # A busca na web só existe na API de respostas da OpenAI, que a gem ainda não usa
  def pesquisar
    corpo = {
      model: RubyLLM.config.default_model,
      input: format(PROMPT, aeroporto: @aeroporto),
      tools: [{ type: "web_search" }],
      reasoning: { effort: "low" }
    }
    resposta = Net::HTTP.post(URI("https://api.openai.com/v1/responses"), corpo.to_json,
                              "Authorization" => "Bearer #{RubyLLM.config.openai_api_key}",
                              "Content-Type" => "application/json")
    dados = JSON.parse(resposta.body)
    raise dados.dig("error", "message").to_s unless resposta.is_a?(Net::HTTPSuccess)

    dados["output"].select { |item| item["type"] == "message" }
                   .flat_map { |item| item["content"] }.pluck("text").join
                   .gsub(/ ?\(\[[^\]]*\]\([^)]*\)\)/, "") # tira as fontes entre parênteses que a busca acrescenta
  end
end
