import { Controller } from "@hotwired/stimulus";

// Previews the URL segment a page gets when its segment field is left blank
export default class extends Controller {
  static targets = ["name", "segment"];

  connect() {
    this.update();
  }

  // Keep in sync with Page.segment_for
  update() {
    this.segmentTarget.placeholder = this.nameTarget.value
      .toLowerCase()
      .replace(/[^a-z0-9_\-\s]/g, "")
      .trim()
      .replace(/\s+/g, "_");
  }
}
