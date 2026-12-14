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
  pair(d.secondary, d.surface, 3); pair(d.tertiary, d.surface, 3); pair(d.error, d.surface, 4.5);
  pair(d.on_primary, d.primary, 4.5); pair(d.on_secondary, d.secondary, 4.5); pair(d.on_tertiary, d.tertiary, 4.5);
  pair(d.on_error, d.error, 4.5); pair(d.on_hover, d.hover, 4.5); pair(d.outline_variant, d.surface, 3); pair(d.outline_variant, d.surface_container, 3);
  ok(cr(d.surface_container, d.surface) >= 1.1, `surface_container lifts from surface (${cr(d.surface_container, d.surface).toFixed(2)}:1 >= 1.1)`);
  ok(lum(d.surface) <= 0.02, `surface is near-black (luminance ${lum(d.surface).toFixed(4)} <= 0.02)`);
  ok(hueGap(d.primary, d.secondary) <= 30 && hueGap(d.primary, d.tertiary) <= 30, `one accent: secondary/tertiary within 30° of primary (${hueGap(d.primary, d.secondary).toFixed(0)}°, ${hueGap(d.primary, d.tertiary).toFixed(0)}°)`);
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
