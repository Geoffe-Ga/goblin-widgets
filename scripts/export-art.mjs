// Writes the drawings into the asset catalog, from the shared look's drawing code (art/art.js).
// Run after art/art.js changes: node scripts/export-art.mjs
import { createRequire } from "node:module";
import { mkdirSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const require = createRequire(import.meta.url);
const { runInThisContext } = require("node:vm");
const { readFileSync } = require("node:fs");
const holder = { exports: {} };
runInThisContext(`(function(module){${readFileSync(join(root, "art/art.js"), "utf8")}\n})`)(holder);
const { IDS, GL, TOOL, GOB, face, K, SK, SD } = holder.exports;

const catalog = join(root, "Sources/GoblinLook/Resources/Art.xcassets");
const info = { info: { author: "xcode", version: 1 } };
const json = (path, value) => writeFileSync(path, JSON.stringify(value, null, 2) + "\n");

rmSync(catalog, { recursive: true, force: true });
mkdirSync(catalog, { recursive: true });
json(join(catalog, "Contents.json"), info);

function add(name, box, body) {
  const [x, y, w, h] = box;
  const folder = join(catalog, `${name}.imageset`);
  mkdirSync(folder);
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="${x} ${y} ${w} ${h}">${body}</svg>\n`;
  writeFileSync(join(folder, `${name}.svg`), svg);
  json(join(folder, "Contents.json"), {
    images: [{ filename: `${name}.svg`, idiom: "universal" }],
    ...info,
    properties: { "preserves-vector-representation": true },
  });
}

const hat = { tell: "hat" };
for (const id of IDS) {
  // 128 units wide. The middle of the face is at 64, 96 of 144.
  add(`head-${id}`, [0, -32, 128, 144], face(id, hat, 64, 64, 1));
  // The tool, centered in a square of 128 units.
  add(`tool-${id}`, [TOOL[id][0] - 64, TOOL[id][1] - 64, 128, 128], TOOL[id][2]);
}
for (const [name, body] of Object.entries(GL)) add(`glyph-${name}`, [-50, -50, 100, 100], body);

console.log(`${IDS.length} heads, ${IDS.length} tools, ${Object.keys(GL).length} glyphs`);
