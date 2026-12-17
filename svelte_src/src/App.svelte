<script>
import {onMount} from "svelte";

let {
  width = 640,
  height = 640,
  inputId = null,
  upperRegionColor = "lightblue",
  upperRegionOpacity = 0.5,
  lowerRegionColor = "lightcoral",
  lowerRegionOpacity = 0.5,
  // Write the legacy, globally named Shiny inputs as well. Off by default:
  // those names are shared by every widget on the page, so the last widget to
  // change wins.
  legacyInputs = false,
} = $props();

// width/height may arrive as CSS strings (e.g. "100%") from R; the SVG
// coordinate system needs numbers, so fall back to the default size
const W = Number(width) > 0 ? Number(width) : 640;
const H = Number(height) > 0 ? Number(height) : 640;

// Minimum horizontal distance between neighbouring points so the boundary
// stays a function of x (no vertical segments, no reordering)
const MIN_GAP = 1;

const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
const scale = (x, domMin, domMax, ranMin, ranMax) => {
  return ((x - domMin) / (domMax - domMin)) * (ranMax - ranMin) + ranMin
}

// Default spline, expressed as fractions of the canvas so it works at any size.
// Points are always kept sorted by x.
let points = $state([
  [0, 1],
  [36 / 640, 440 / 640],
  [185 / 640, 440 / 640],
  [310 / 640, 280 / 640],
  [480 / 640, 480 / 640],
  [1, 0],
].map(([fx, fy]) => ({x: fx * W, y: fy * H})));

let selected = $state(points[0]);
let svg;
let dragging = null;

const toPoint = p => `${p.x},${p.y}`;
// Outside the first/last point the boundary is held flat, matching
// stats::approxfun(rule = 2) on the R side
let first = $derived(points[0]);
let last = $derived(points[points.length - 1]);
let linePoints = $derived(points.map(toPoint).join(" "));
let upperPolygon = $derived(
  [{x: 0, y: 0}, {x: 0, y: first.y}, ...points, {x: W, y: last.y}, {x: W, y: 0}]
    .map(toPoint).join(" ")
);
let lowerPolygon = $derived(
  [{x: 0, y: H}, {x: 0, y: first.y}, ...points, {x: W, y: last.y}, {x: W, y: H}]
    .map(toPoint).join(" ")
);

const translateCoords = function() {
  return points.map(p => [
    scale(p.x, 0, W, -1, 1),
    scale(p.y, 0, H, 1, -1) // switch y axis
  ]);
}

const sendToShiny = function() {
  // `Shiny` is provided by the host page, not by this bundle
  const shiny = globalThis.Shiny;
  if (!shiny || typeof shiny.setInputValue !== "function") return;
  const coords = JSON.stringify(translateCoords());
  if (inputId) {
    shiny.setInputValue(`${inputId}_coords`, coords, { priority: "event" });
  }
  if (legacyInputs) {
    // Legacy input names, only for existing apps (see the prop docs)
    shiny.setInputValue("svelte_data", coords, { priority: "event" });
    shiny.setInputValue("app-primary-svelte_data", coords, { priority: "event" });
  }
}

// Returns null when the SVG has no layout (e.g. it is hidden in an inactive
// tab or a collapsed panel), where getScreenCTM() gives null
const toSvgCoords = function(e) {
  const ctm = svg.getScreenCTM();
  if (!ctm) return null;
  const pt = svg.createSVGPoint();
  pt.x = e.clientX;
  pt.y = e.clientY;
  const p = pt.matrixTransform(ctm.inverse());
  return {x: clamp(p.x, 0, W), y: clamp(p.y, 0, H)};
}

// Allowed x range for the point at index i, keeping neighbours apart
const xBounds = function(i) {
  const lo = i > 0 ? points[i - 1].x + MIN_GAP : 0;
  const hi = i < points.length - 1 ? points[i + 1].x - MIN_GAP : W;
  return [lo, hi];
}

const onPointerDown = function(e) {
  if (e.button !== 0) return;
  const p = toSvgCoords(e);
  if (!p) return;
  const index = e.target.dataset?.index;

  if (index !== undefined) {
    dragging = points[Number(index)];
  } else {
    // Insert a new point between its neighbours
    let i = points.findIndex(q => q.x > p.x);
    if (i === -1) i = points.length;
    const lo = i > 0 ? points[i - 1].x + MIN_GAP : 0;
    const hi = i < points.length ? points[i].x - MIN_GAP : W;
    if (lo > hi) return; // no room between neighbours
    points.splice(i, 0, {x: clamp(p.x, lo, hi), y: p.y});
    dragging = points[i];
  }

  selected = dragging;
  svg.setPointerCapture(e.pointerId);
  e.preventDefault();
}

const onPointerMove = function(e) {
  if (!dragging) return;
  const p = toSvgCoords(e);
  if (!p) return;
  const [lo, hi] = xBounds(points.indexOf(dragging));
  // Neighbours can end up MIN_GAP apart, leaving no room to move
  if (lo > hi) return;
  dragging.x = clamp(p.x, lo, hi);
  dragging.y = p.y;
}

// Arrow keys nudge the selected point (Shift moves 10 units), so the editor
// is usable without a pointer
const onKeyDown = function(e) {
  if (!selected) return;
  const step = e.shiftKey ? 10 : 1;
  const dx = e.key === "ArrowLeft" ? -step : e.key === "ArrowRight" ? step : 0;
  const dy = e.key === "ArrowUp" ? -step : e.key === "ArrowDown" ? step : 0;
  if (dx === 0 && dy === 0) return;

  const i = points.indexOf(selected);
  if (i === -1) return;

  e.preventDefault();
  const [lo, hi] = xBounds(i);
  if (lo <= hi) selected.x = clamp(selected.x + dx, lo, hi);
  selected.y = clamp(selected.y + dy, 0, H);
  sendToShiny();
}

const onPointerUp = function(e) {
  if (!dragging) return;
  dragging = null;
  if (svg.hasPointerCapture(e.pointerId)) svg.releasePointerCapture(e.pointerId);
  sendToShiny();
}

onMount(sendToShiny);

const handleDownload = function() {
  sendToShiny();
  const blob = new Blob([JSON.stringify(translateCoords())], {type: 'application/json'})
  const url = window.URL.createObjectURL(blob)
  const link = document.createElement("a")
  link.download = "coords.json"
  link.href = url
  document.body.appendChild(link)
  link.click()
  link.remove()
  window.URL.revokeObjectURL(url)
}

</script>

<div style="border: 1px solid black; width: 100%; height: 100%">
  <!-- The canvas is an interactive drawing surface: role=application plus
       focus and arrow-key support is intentional -->
  <!-- svelte-ignore a11y_no_noninteractive_element_interactions -->
  <!-- svelte-ignore a11y_no_noninteractive_tabindex -->
  <svg
    bind:this={svg}
    viewBox={`0 0 ${W} ${H}`}
    style="display: block; width: 100%; height: 100%; touch-action: none"
    role="application"
    tabindex="0"
    aria-label="Decision boundary editor: drag the markers to move points, click on the canvas to add a point, or focus the canvas and use the arrow keys to move the selected point (hold Shift for larger steps)"
    onpointerdown={onPointerDown}
    onpointermove={onPointerMove}
    onpointerup={onPointerUp}
    onpointercancel={onPointerUp}
    onkeydown={onKeyDown}
  >
    <rect width={W} height={H} fill="transparent" />
    <polygon class="passive" points={upperPolygon} fill={upperRegionColor} opacity={upperRegionOpacity} />
    <polygon class="passive" points={lowerPolygon} fill={lowerRegionColor} opacity={lowerRegionOpacity} />
    {#if first.x > 0}
      <line class="passive" x1="0" y1={first.y} x2={first.x} y2={first.y} stroke="black" stroke-width="1.5" stroke-dasharray="4 4" />
    {/if}
    {#if last.x < W}
      <line class="passive" x1={last.x} y1={last.y} x2={W} y2={last.y} stroke="black" stroke-width="1.5" stroke-dasharray="4 4" />
    {/if}
    <polyline class="passive" points={linePoints} fill="none" stroke="black" stroke-width="1.5" />
    {#each points as p, i (p)}
      <g transform={`translate(${p.x},${p.y})`}>
        <circle r="30" fill="transparent" data-index={i} />
        <circle class="passive marker" r="5" stroke="black" stroke-width="1.5"
          fill={p === selected ? "lightblue" : "black"} />
      </g>
    {/each}
  </svg>
</div>
<div style="width: 100%; padding-top: 1em; display: flex; justify-content: center; align-items: center">
  <input style="padding: 1em; color: white; background-color: black; border-radius: 1em" type="button" value="Download boundary" onclick={handleDownload}/>
</div>

<style>
  .passive {
    pointer-events: none;
  }
  .marker {
    animation: grow 750ms ease-out;
  }
  @keyframes grow {
    from { transform: scale(0); }
    to { transform: scale(1); }
  }
</style>
