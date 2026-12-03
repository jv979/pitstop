import { Controller } from "@hotwired/stimulus"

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

    // As plaquinhas ficam ao lado do ponto, por isso a margem maior nas laterais
    const lateral = this.element.clientWidth > 500 ? 175 : 115
    this.map = new maplibregl.Map({
      container: this.telaTarget,
      style: "/mapa.json",
      bounds: bounds,
      fitBoundsOptions: { padding: { top: 36, bottom: 40, left: lateral, right: lateral }, maxZoom: 14 },
      interactive: false,
      attributionControl: false // o crédito está embaixo do mapa
    })

    this.map.on("load", () => this.ligar(lugares))
    this.pontosValue.forEach(ponto => this.marcar(maplibregl, ponto, bounds.getCenter().lng))
    this.conferirEspaco()
  }

  disconnect() {
    if (this.map) this.map.remove()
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
    marcador.className = ponto.lugar[0] < meio ? "ponto esquerda" : "ponto"

    const placa = document.createElement("b")
    const nome = document.createElement("span")
    placa.textContent = ponto.hora
    nome.textContent = ` ${ponto.nome}`
    placa.append(nome)
    marcador.append(placa)

    new maplibregl.Marker({ element: marcador }).setLngLat(ponto.lugar).addTo(this.map)
  }

  // Plaquinha em cima de outra vai para o outro lado. Se ainda não couber, o mapa mostra só a hora
  conferirEspaco() {
    const pontos = [...this.element.querySelectorAll(".ponto")]
    pontos.forEach((ponto, i) => {
      if (pontos.slice(0, i).some(outro => this.bate(ponto, outro))) ponto.classList.toggle("esquerda")
    })

    const mapa = this.element.getBoundingClientRect()
    const aeroporto = this.element.querySelector(".mapa-aeroporto")
    const aperto = pontos.some((ponto, i) => {
      const placa = this.placa(ponto)
      return placa.left < mapa.left || placa.right > mapa.right ||
        pontos.slice(0, i).some(outro => this.bate(ponto, outro)) ||
        (aeroporto && this.bate(ponto, aeroporto))
    })
    this.element.classList.toggle("so-hora", aperto)
  }

  placa(elemento) {
    return (elemento.querySelector("b") || elemento).getBoundingClientRect()
  }

  bate(um, outro) {
    const a = this.placa(um)
    const b = this.placa(outro)
    return a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom
  }
}
