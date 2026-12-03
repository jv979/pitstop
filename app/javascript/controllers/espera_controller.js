import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="espera"
export default class extends Controller {
  static targets = ["aviso", "botao", "campo"]

  // Mostra o aviso quando o formulário é enviado e esconde quando a resposta chega
  call() {
    this.avisoTarget.classList.toggle("d-none")
  }

  // A mensagem já foi enviada: o campo fica vazio
  limpar() {
    this.campoTarget.value = ""
  }

  // Enter envia, Shift+Enter pula linha (isComposing: a pessoa ainda está montando um acento)
  enviar(event) {
    if (event.shiftKey || event.isComposing) return

    event.preventDefault()
    this.botaoTarget.click()
  }
}
