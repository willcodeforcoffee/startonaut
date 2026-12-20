import { Controller } from "@hotwired/stimulus";
import Sortable from "sortablejs";

// Drag and drop for a page's widgets. Dropping one submits its move form with the new position.
export default class extends Controller {
  connect() {
    this.sortable = Sortable.create(this.element, {
      handle: "[data-widget-sort-handle]",
      animation: 150,
      onEnd: this.move,
    });
  }

  disconnect() {
    this.sortable.destroy();
  }

  move({ item, oldIndex, newIndex }) {
    if (oldIndex === newIndex) return;

    const position = item.querySelector("[data-widget-sort-position]");
    position.disabled = false;
    position.value = newIndex;
    position.form.requestSubmit();
  }
}
