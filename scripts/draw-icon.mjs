// Draws the app icon: the goblin that all eight share, with no hat, peeking over a bubble of widgets.
// npm install --no-save @resvg/resvg-js && node scripts/draw-icon.mjs
import { createRequire } from "node:module";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { runInThisContext } from "node:vm";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const { Resvg } = createRequire(join(process.cwd(), "x.js"))("@resvg/resvg-js");
const holder = { exports: {} };
runInThisContext(`(function(module){${readFileSync(join(root, "art/art.js"), "utf8")}\n})`)(holder);
const { face } = holder.exports;
const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
<rect width="1024" height="1024" fill="#e4f0d4"/>
<path d="M0 700Q512 560 1024 700V1024H0Z" fill="#6f9f3a"/>
${face("habit", { tell: "icon" }, 512, 470, 6.6)}
<circle cx="512" cy="862" r="330" fill="#1f1c17" opacity=".2"/>
<circle cx="512" cy="838" r="330" fill="#fff"/><circle cx="512" cy="838" r="287" fill="#fbf8f0"/>
${[["#d9822b", 384, 640], ["#6b4c9a", 524, 640], ["#b5362e", 384, 780], ["#1f7272", 524, 780]]
  .map(([color, x, y]) => `<rect x="${x}" y="${y}" width="116" height="116" rx="30" fill="${color}"/>`).join("")}
</svg>`;
const icon = join(root, "App/GoblinWidgets/Assets.xcassets/AppIcon.appiconset/icon.png");
writeFileSync(icon, new Resvg(svg, { fitTo: { mode: "width", value: 1024 } }).render().asPng());
