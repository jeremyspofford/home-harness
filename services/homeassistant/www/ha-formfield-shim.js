// Stand-in for <ha-formfield>, which Home Assistant's frontend dropped (seen in
// frontend 20261125). Custom card editors that still use it (Week Planner,
// Bubble Card) otherwise show their toggles with no labels. It puts the label
// text next to the control and lets a click on the text toggle the control.
// Does nothing if Home Assistant defines ha-formfield again.
if (!customElements.get("ha-formfield")) {
  class HaFormfieldShim extends HTMLElement {
    static get observedAttributes() { return ["label", "alignend"]; }
    constructor() {
      super();
      const root = this.attachShadow({ mode: "open" });
      root.innerHTML = `
        <style>
          :host { display: flex; align-items: center; gap: 12px; min-height: 40px;
                  color: var(--primary-text-color); font-family: var(--paper-font-body1_-_font-family, inherit); }
          :host([alignend]) { flex-direction: row-reverse; justify-content: space-between; }
          span { cursor: pointer; font-size: var(--ha-font-size-m, 14px); line-height: 1.4; }
        </style>
        <slot></slot><span part="label"></span>`;
      this._text = root.querySelector("span");
      this._text.addEventListener("click", () => {
        const control = this.querySelector("ha-switch, ha-checkbox, ha-radio, input");
        if (control && !control.disabled) control.click();
      });
    }
    get label() { return this._label ?? this.getAttribute("label") ?? ""; }
    set label(v) { this._label = v; this._render(); }
    attributeChangedCallback() { this._render(); }
    connectedCallback() { this._render(); }
    _render() { if (this._text) this._text.textContent = this.label; }
  }
  customElements.define("ha-formfield", HaFormfieldShim);
}
