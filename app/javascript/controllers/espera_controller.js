import { Controller } from "@hotwired/stimulus"

// Connects to data-controller="espera"
export default class extends Controller {
  static targets = ["aviso"]

  // Mostra o aviso quando o formulário é enviado e esconde quando a resposta chega
  call() {
    this.avisoTarget.classList.toggle("d-none")
  }
}
