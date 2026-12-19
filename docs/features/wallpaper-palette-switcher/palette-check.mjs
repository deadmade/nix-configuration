#!/usr/bin/env node
// Usage: node palette-check.mjs <palette.json>...
// Checks a Noctalia v2 palette (dark variant) for keys, hex format and contrast floors.
import { readFileSync } from "node:fs";

const ROLES = ["primary", "on_primary", "secondary", "on_secondary", "tertiary", "on_tertiary", "error", "on_error",
  "surface", "on_surface", "surface_container", "on_surface_variant", "outline_variant", "hover", "on_hover"];
const TERM = ["background", "foreground", "cursor", "cursor_text", "selection_bg", "selection_fg"];
const ANSI = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"];
const HEX = /^#[0-9a-fA-F]{6}$/;

const lin = c => (c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4);
const lum = h => { const n = parseInt(h.slice(1), 16); return 0.2126 * lin((n >> 16 & 255) / 255) + 0.7152 * lin((n >> 8 & 255) / 255) + 0.0722 * lin((n & 255) / 255); };
const cr = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };
const hue = h => { const n = parseInt(h.slice(1), 16); const [r, g, b] = [(n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255];
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn; if (!d) return null;
  let H = mx === r ? ((g - b) / d) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4; return (H * 60 + 360) % 360; };
const oklab = h => { const n = parseInt(h.slice(1), 16); const [r, g, b] = [n >> 16 & 255, n >> 8 & 255, n & 255].map(c => lin(c / 255));
  const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b), m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b), s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return [0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s, 0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s]; };
const dist = (a, b) => { const x = oklab(a), y = oklab(b); return Math.hypot(x[0] - y[0], x[1] - y[1], x[2] - y[2]); };
const tint = (a, b) => { const x = oklab(a), y = oklab(b); return Math.hypot(x[1] - y[1], x[2] - y[2]); };
const hueGap = (a, b) => { const x = hue(a), y = hue(b); if (x === null || y === null) return 180; const d = Math.abs(x - y); return Math.min(d, 360 - d); };

let failed = false;
for (const file of process.argv.slice(2)) {
  const out = [];
  const ok = (cond, msg) => { out.push(`${cond ? "PASS" : "FAIL"} ${msg}`); if (!cond) failed = true; };
  let p;
  try { p = JSON.parse(readFileSync(file, "utf8")); } catch (e) { console.log(`FAIL ${file}: ${e.message}`); failed = true; continue; }
  ok(p.version === 2, "version is 2");
  ok(["Rice Red", "Rice Green", "Rice Dusk"].includes(p.base), `base "${p.base}" is a palette family`);
  const d = p.dark ?? {};
  for (const k of ROLES) ok(HEX.test(d[k] ?? ""), `dark.${k} is #rrggbb`);
  const t = d.terminal ?? {};
  for (const k of TERM) ok(HEX.test(t[k] ?? ""), `terminal.${k} is #rrggbb`);
  for (const g of ["normal", "bright"]) for (const k of ANSI) ok(HEX.test(t[g]?.[k] ?? ""), `terminal.${g}.${k} is #rrggbb`);
  if (out.some(l => l.startsWith("FAIL"))) { console.log(`== ${file}\n${out.join("\n")}`); continue; }
  const pair = (fg, bg, min) => ok(cr(fg, bg) >= min, `${cr(fg, bg).toFixed(2)}:1 >= ${min} (${fg} on ${bg})`);
  pair(d.on_surface, d.surface, 7); pair(d.on_surface, d.surface_container, 4.5);
  pair(d.on_surface_variant, d.surface, 4.5); pair(d.primary, d.surface, 4.5); pair(d.primary, d.surface_container, 3);
  pair(d.secondary, d.surface, 4.5); pair(d.tertiary, d.surface, 4.5); pair(d.error, d.surface, 4.5);
  pair(d.on_primary, d.primary, 4.5); pair(d.on_secondary, d.secondary, 4.5); pair(d.on_tertiary, d.tertiary, 4.5);
  pair(d.on_error, d.error, 4.5); pair(d.on_hover, d.hover, 4.5); pair(d.outline_variant, d.surface, 3); pair(d.outline_variant, d.surface_container, 3);
  ok(cr(d.surface_container, d.surface) >= 1.1, `surface_container lifts from surface (${cr(d.surface_container, d.surface).toFixed(2)}:1 >= 1.1)`);
  ok(lum(d.surface) <= 0.02, `surface is near-black (luminance ${lum(d.surface).toFixed(4)} <= 0.02)`);
  for (const [a, b, min] of [["primary", "secondary", 0.1], ["primary", "tertiary", 0.06], ["secondary", "tertiary", 0.06]]) ok(tint(d[a], d[b]) >= min, `${a} and ${b} are two colours, not two shades (OKLab a/b distance ${tint(d[a], d[b]).toFixed(3)} >= ${min})`);
  for (const [a, b, min] of [["secondary", "error", 0.08], ["tertiary", "error", 0.08], ["secondary", "on_surface_variant", 0.05]]) ok(dist(d[a], d[b]) >= min, `${a} tells apart from ${b} (OKLab distance ${dist(d[a], d[b]).toFixed(3)} >= ${min})`);
  ok(hueGap(d.error, d.primary) >= 20 || Math.abs(cr(d.error, d.surface) - cr(d.primary, d.surface)) >= 2, `error tells apart from primary (hue gap ${hueGap(d.error, d.primary).toFixed(0)}°)`);
  pair(t.foreground, t.background, 7); pair(t.cursor_text, t.cursor, 4.5); pair(t.selection_fg, t.selection_bg, 4.5);
  for (const k of ["red", "green", "yellow", "blue", "magenta", "cyan", "white"]) { pair(t.normal[k], t.background, 4.5); pair(t.bright[k], t.background, 4.5); }
  pair(t.bright.black, t.background, 3);
  const ref = { red: 0, yellow: 55, green: 120, cyan: 185, blue: 225, magenta: 300 };
  for (const [k, h0] of Object.entries(ref)) for (const g of ["normal", "bright"]) {
    const h = hue(t[g][k]); const gap = h === null ? 180 : Math.min(Math.abs(h - h0), 360 - Math.abs(h - h0));
    ok(gap <= 40, `terminal.${g}.${k} keeps its hue (${h === null ? "grey" : h.toFixed(0) + "°"}, within 40° of ${h0}°)`);
  }
  console.log(`== ${file}\n${out.join("\n")}`);
}
process.exit(failed ? 1 : 0);
