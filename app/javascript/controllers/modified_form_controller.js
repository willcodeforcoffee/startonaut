import { Controller } from "@hotwired/stimulus";

// Enables a form's Save button, and shows a "Modified" indicator, only while one of its fields
// differs from the value it was rendered with. Without JavaScript the button simply stays enabled.
export default class extends Controller {
  static targets = ["submit", "indicator"];

  connect() {
    this.update();
  }

  update() {
    const modified = Array.from(this.element.elements).some(isModified);
    this.submitTarget.disabled = !modified;
    this.indicatorTarget.textContent = modified ? "Modified" : "";
  }
}

function isModified(field) {
  if (field.disabled || field.type === "hidden" || field.type === "submit") return false;
  if (field instanceof HTMLSelectElement) {
    return Array.from(field.options).some((option) => option.selected !== option.defaultSelected);
  }
  if (field.type === "checkbox" || field.type === "radio") return field.checked !== field.defaultChecked;
  return field.value !== field.defaultValue;
}
