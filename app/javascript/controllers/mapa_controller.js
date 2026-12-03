import { Controller } from "@hotwired/stimulus"

// Onde a plaquinha pode ficar em volta da bolinha
const LADOS = ["direita", "esquerda", "cima", "baixo"]

// Connects to data-controller="mapa"
export default class extends Controller {
  static targets = ["tela"]
  static values = { pontos: Array }

  async connect() {
    const { default: maplibregl } = await import("maplibre-gl")
    if (!this.element.isConnected) return

    const lugares = this.pontosValue.map(ponto => ponto.lugar)
    const bounds = new maplibregl.LngLatBounds()
    lugares.forEach(lugar => bounds.extend(lugar))

    // Espaço nas laterais para o nome das paradas
    const lateral = this.element.clientWidth > 500 ? 175 : 115
    this.map = new maplibregl.Map({
      container: this.telaTarget,
      style: "/mapa.json",
      bounds: bounds,
      fitBoundsOptions: this.margem(lateral),
      interactive: false,
      attributionControl: false // o crédito está embaixo do mapa
    })

    this.map.on("load", () => this.ligar(lugares))
    this.pontosValue.forEach(ponto => this.marcar(maplibregl, ponto, bounds.getCenter().lng))

    // Se os nomes não couberem, o mapa mostra só a hora e chega mais perto
    if (!this.arrumarPlacas()) {
      this.element.classList.add("so-hora")
      this.map.fitBounds(bounds, { ...this.margem(50), animate: false })
      this.arrumarPlacas()
    }
  }

  disconnect() {
    if (this.map) this.map.remove()
  }

  margem(lateral) {
    return { padding: { top: 45, bottom: 50, left: lateral, right: lateral }, maxZoom: 14 }
  }

  // Linha pontilhada na ordem das paradas
  ligar(lugares) {
    this.map.addSource("ordem", {
      type: "geojson",
      data: { type: "Feature", properties: {}, geometry: { type: "LineString", coordinates: lugares } }
    })
    this.map.addLayer({
      id: "ordem",
      type: "line",
      source: "ordem",
      paint: { "line-color": "#141B2A", "line-width": 1.5, "line-dasharray": [2, 3] }
    })
  }

  // Bolinha no lugar exato e plaquinha para o lado de fora
  marcar(maplibregl, ponto, meio) {
    const marcador = document.createElement("div")
    marcador.className = "ponto"
    marcador.dataset.lado = ponto.lugar[0] < meio ? "esquerda" : "direita"

    const placa = document.createElement("b")
    const nome = document.createElement("span")
    placa.textContent = ponto.hora
    nome.textContent = ` ${ponto.nome}`
    placa.append(nome)
    marcador.append(placa)

    new maplibregl.Marker({ element: marcador }).setLngLat(ponto.lugar).addTo(this.map)
  }

  // Põe cada plaquinha no lado livre que menos cobre a linha. Devolve false se alguma não couber
  arrumarPlacas() {
    const pontos = [...this.element.querySelectorAll(".ponto")]
    const aeroporto = this.element.querySelector(".mapa-aeroporto")
    const ocupados = aeroporto ? [...pontos, aeroporto] : [...pontos]
    const linha = this.pontosDaLinha(pontos)

    return pontos.map(ponto => {
      const placa = ponto.querySelector("b")
      const preferido = ponto.dataset.lado
      const livres = [preferido, ...LADOS].map(lado => {
        ponto.dataset.lado = lado
        const cabe = this.cabe(placa, ocupados.filter(outro => outro !== ponto))
        return { lado, cabe, cobre: this.quantoCobre(placa, linha) }
      }).filter(opcao => opcao.cabe).sort((a, b) => a.cobre - b.cobre)

      ponto.dataset.lado = livres.length > 0 ? livres[0].lado : preferido
      ocupados.push(placa)
      return livres.length > 0
    }).every(Boolean)
  }

  cabe(placa, ocupados) {
    const a = placa.getBoundingClientRect()
    const mapa = this.element.getBoundingClientRect()
    const dentro = a.left > mapa.left + 8 && a.right < mapa.right - 8 &&
      a.top > mapa.top + 8 && a.bottom < mapa.bottom - 8

    return dentro && !ocupados.some(outro => {
      const b = outro.getBoundingClientRect()
      return a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom
    })
  }

  // 50 pontinhos em cada trecho da linha, para saber por onde ela passa na tela
  pontosDaLinha(pontos) {
    const centros = pontos.map(ponto => {
      const bolinha = ponto.getBoundingClientRect()
      return { x: bolinha.left + bolinha.width / 2, y: bolinha.top + bolinha.height / 2 }
    })
    return centros.slice(1).flatMap((fim, i) => {
      const inicio = centros[i]
      return Array.from({ length: 50 }, (_, n) => ({
        x: inicio.x + (fim.x - inicio.x) * n / 50,
        y: inicio.y + (fim.y - inicio.y) * n / 50
      }))
    })
  }

  // Quantos pontinhos da linha ficam embaixo da plaquinha
  quantoCobre(placa, linha) {
    const a = placa.getBoundingClientRect()
    return linha.filter(({ x, y }) => x > a.left && x < a.right && y > a.top && y < a.bottom).length
  }
}
