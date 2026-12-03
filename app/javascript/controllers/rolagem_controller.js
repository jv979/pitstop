import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="rolagem"
export default class extends Controller {
  connect() {
    this.olhar()
    // Toda vez que a conversa muda na tela, a página desce junto
    this.observer = new MutationObserver(() => this.descer())
    this.observer.observe(this.element, { childList: true, subtree: true })
  }

  disconnect() {
    this.observer.disconnect()
  }

  // Se a pessoa subiu para ler, a página para de descer
  olhar() {
    const falta = document.body.scrollHeight - window.innerHeight - window.scrollY
    this.seguir = falta < 50
  }

  // Quem envia uma mensagem quer ver a resposta
  acompanhar() {
    this.seguir = true
  }

  descer() {
    if (!this.seguir) return

    // O roteiro pronto é lido de cima para baixo: para no começo da resposta
    const roteiro = this.element.querySelector(".ao-vivo:last-child .paradas")
    if (roteiro) {
      roteiro.closest(".msg").scrollIntoView({ block: "start", behavior: "instant" })
      this.seguir = false
    } else {
      window.scrollTo({ top: document.body.scrollHeight, behavior: "instant" })
    }
  }
}
