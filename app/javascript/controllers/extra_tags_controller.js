import { Controller } from "@hotwired/stimulus";

// Adds and removes the extra tag rows of a widget's settings form. A saved row is hidden and marked
// with _destroy, so that saving the form removes it; a new row is simply taken out of the form.
export default class extends Controller {
  static targets = ["template", "row", "add", "destroy"];
  static values = { max: Number };

  connect() {
    this.toggleAdd();
  }

  add() {
    const index = `${Date.now()}${Math.floor(Math.random() * 1000)}`;
    this.addTarget.parentElement.insertAdjacentHTML("beforebegin", this.templateTarget.innerHTML.replaceAll("NEW_RECORD", index));
    this.changed();
    this.visibleRows().at(-1)?.querySelector("select")?.focus();
  }

  remove(event) {
    const row = event.target.closest("[data-extra-tags-target='row']");
    if (row.dataset.newRecord === "true") {
      row.remove();
    } else {
      row.querySelector("[data-extra-tags-target='destroy']").value = "1";
      row.hidden = true;
    }
    this.changed();
    this.addTarget.focus();
  }

  changed() {
    this.toggleAdd();
    this.element.dispatchEvent(new Event("change", { bubbles: true }));
  }

  toggleAdd() {
    this.addTarget.hidden = this.visibleRows().length >= this.maxValue;
  }

  visibleRows() {
    return this.rowTargets.filter((row) => !row.hidden);
  }
}
