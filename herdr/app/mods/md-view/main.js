// A floating window for focused Markdown reading, opened from the Files panel's ⧉ button.
// Size steps as shares of the app window (the host clamps shares to fit); native drag for position.
import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex, TextView } from "gpui-base";
import { props, closeOverlay, readTextFile, watchFolder, theme, shared, setShared } from "herdr";

const MAX = 400000;
const STEPS = [
  { name: "S", width: 0.35, height: 0.5 },
  { name: "M", width: 0.5, height: 0.75 },
  { name: "L", width: 0.75, height: 0.95 },
];

export default class MdView extends View {
  init(_props, cx) {
    const p = props() ?? {};
    this.overlay = p.overlay;
    this.file = p.file;
    this.on = p.on ?? null;
    this.root = p.root ?? "";
    this.raw = false;
    this.text = null;
    this.error = null;
    this.step = shared("md-view.size")?.step ?? "M";
    if (!this.file) return;
    this.load(cx);
    this.watch(cx);
  }

  async load(cx) {
    try {
      const text = await readTextFile(this.file, { on: this.on });
      if (this.file !== props().file) return;
      if (text === null) { this.error = "This file is no longer available"; }
      else if (text.includes("\0")) { this.error = "Binary file · no preview"; }
      else {
        this.error = null;
        this.text = text.length > MAX ? text.slice(0, MAX) + "\n\n… (file truncated)" : text;
      }
    } catch (e) { this.error = String(e); this.text = null; }
    cx.notify();
  }

  watch(cx) {
    const folder = this.file.slice(0, this.file.lastIndexOf("/")) || "/";
    cx.spawn(async cx => {
      try {
        for (;;) {
          await watchFolder(folder);
          if (this.raw) continue;
          this.load(cx);
        }
      } catch { /* no live reload here */ }
    });
  }

  name() { return (this.file ?? "").split("/").pop() ?? ""; }

  render(cx) {
    const t = theme();
    const sizeBtn = s => div().id(`md-size-${s.name}`).w(24).h(22).rounded(6).cursor_pointer().flex_none()
      .items_center().justify_center().text_size(11)
      .text_color(this.step === s.name ? t.accent : t.muted)
      .when(this.step === s.name, el => el.bg(t.selected))
      .on_click((_e, cx) => { this.step = s.name; setShared("md-view.size", { step: s.name }); cx.notify(); })
      .child(s.name);
    const header = h_flex().h(34).flex_none().pl(12).pr(6).gap(6).items_center()
      .on_mouse_down("left", (_e, cx) => cx.stop_propagation())
      .child(svg("mods/files-md/file.svg").size(13).flex_none().text_color(t.muted))
      .child(div().flex_1().min_w(0).truncate().text_size(12).font_semibold().text_color(t.muted).child(this.name()))
      .children(STEPS.map(sizeBtn))
      .child(div().id("md-raw").h(22).px(8).rounded(6).cursor_pointer().flex_none().items_center().justify_center().text_size(11)
        .text_color(this.raw ? t.accent : t.muted)
        .when(this.raw, el => el.bg(t.selected))
        .on_click((_e, cx) => { this.raw = !this.raw; cx.notify(); })
        .child(this.raw ? "Rendered" : "Raw"))
      .child(div().id("md-close").w(22).h(22).rounded(6).cursor_pointer().flex_none().items_center().justify_center().text_size(13).text_color(t.muted)
        .hover(s => s.bg(t.hover))
        .on_click((_e, cx) => closeOverlay(this.overlay))
        .child("✕"));
    const body = this.error
      ? div().p(12).text_size(12).text_color(t.dim).child(this.error)
      : this.text === null
        ? div().p(12).text_size(12).text_color(t.dim).child("Loading…")
        : this.raw
          ? v_flex().id("md-raw-body").flex_1().min_h(0).overflow_y_scrollbar().p(12).gap(2).text_size(12).font_family("monospace")
            .children(this.text.split("\n").map((line, i) => div().child(line || " ")))
          : v_flex().id("md-body").flex_1().min_h(0).overflow_y_scrollbar().px(14).py(10)
            .child(TextView.markdown("md-render", this.text).flex_1());
    return v_flex().id("md-view").size_full().min_h(0).bg(t.background).text_color(t.foreground)
      .child(header).child(body);
  }
}
