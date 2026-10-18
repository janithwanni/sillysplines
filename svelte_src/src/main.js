import { mount, unmount } from "svelte";
import "./app.css";
import App from "./App.svelte";

// `target` may be a DOM element or the id of one
export default function sillysplines(target = "app", props = {}) {
  const el =
    typeof target === "string" ? document.getElementById(target) : target;
  if (!el) {
    throw new Error(`sillysplines: target element '${target}' not found`);
  }
  const app = mount(App, {
    target: el,
    props: { inputId: el.id || null, ...props },
    // TODO: Add an option to pass the initial spline as a prop
    // TODO: Future props to add
    // spline color, stroke-width
    // point color, radius, toAnimate, highlightColor
    // showDownload
  });
  return {
    app,
    destroy: () => unmount(app),
  };
}
