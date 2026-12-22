import { Controller } from "@hotwired/stimulus";

// Enables a form's Save button, and shows a "Modified" indicator, only while what it would submit
// differs from what it was rendered with (so added and removed fields count as changes too).
// Without JavaScript the button simply stays enabled.
export default class extends Controller {
  static targets = ["submit", "indicator"];

  connect() {
    this.saved = this.serialize();
    this.update();
  }

  update() {
    const modified = this.serialize() !== this.saved;
    this.submitTarget.disabled = !modified;
    this.indicatorTarget.textContent = modified ? "Modified" : "";
  }

  serialize() {
    return new URLSearchParams(new FormData(this.element)).toString();
  }
}
