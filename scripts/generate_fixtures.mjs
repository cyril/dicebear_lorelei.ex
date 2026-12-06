#!/usr/bin/env node
/**
 * Generates test/fixtures/upstream.terms: reference avatars rendered by the
 * upstream JavaScript packages, stored as MD5 digests of the SVG and of the
 * data URI.
 *
 * Usage:
 *
 *   npm install --no-save @dicebear/core@9.4.3 @dicebear/lorelei@9.4.2
 *   node scripts/generate_fixtures.mjs
 */

import { createHash } from "node:crypto";
import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { createAvatar } from "@dicebear/core";
import * as lorelei from "@dicebear/lorelei";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const version = (name) =>
  JSON.parse(readFileSync(join(root, "node_modules", name, "package.json"), "utf8")).version;

const properties = lorelei.schema.properties;
const keys = (suffix) => Object.keys(properties).filter((key) => key.endsWith(suffix));
const colorKeys = keys("Color");
const probabilityKeys = keys("Probability");
const variantKeys = Object.keys(properties).filter((key) => properties[key].items?.enum);

// A fixed linear congruential generator keeps the file reproducible.
let state = 12345;
const random = (n) => {
  state = (Math.imul(state, 1103515245) + 12345) >>> 0;
  return (state >>> 8) % n;
};
const times = (n, fn) => Array.from({ length: n }, fn);
const hex = () => times(6, () => "0123456789abcdefABCDEF"[random(22)]).join("");
const color = () => (random(12) === 0 ? "transparent" : hex());

const cases = [];
const add = (seed, options = {}) => cases.push([seed, options]);

// Seeds: empty, non-ASCII, surrogate pairs, and both sides of the length limit.
[
  "", "Felix", "Mia", "a", " ", "0", "user@example.com", "héllo wörld", "日本語", "🎲", "a😀b",
  "x".repeat(1023), "x".repeat(1024), "x".repeat(1025), "é".repeat(1030),
  "😀".repeat(511) + "a😀", "😀".repeat(600),
].forEach((seed) => add(seed));
times(100, (_, i) => add(`seed${i}`));

// Every variant of every component, all of them visible.
const visible = Object.fromEntries(probabilityKeys.map((key) => [key, 100]));
for (const key of variantKeys) {
  for (const variant of properties[key].items.enum) add("variant", { ...visible, [key]: [variant] });
}

// Transforms over their whole range.
for (let scale = 0; scale <= 200; scale++) add("scale", { scale });
for (let rotate = 0; rotate <= 360; rotate += 9) add("rotate", { rotate });
for (let radius = 0; radius <= 50; radius++) add("radius", { radius, clip: radius % 2 === 0 });
for (let n = -100; n <= 100; n++) add("translate", { translateX: n, translateY: (n * 7) % 101 });
for (const size of [1, 64, 1000000]) add("size", { size, flip: true });

// Backgrounds: from no color to six, in every type combination.
for (let count = 0; count <= 6; count++) {
  for (const backgroundType of [["solid"], ["gradientLinear"], ["solid", "gradientLinear"], []]) {
    times(4, (_, i) => add(`background${i}`, {
      backgroundColor: times(count, hex),
      backgroundType,
      backgroundRotation: times(random(4), () => random(721) - 360),
    }));
  }
}
add("transparent", { backgroundColor: ["transparent"] });
add("transparent", { backgroundColor: ["ff0000", "transparent", "00ff00"] });
add("transparent", { hairColor: ["transparent"], skinColor: [] });

// Random combinations of everything.
times(300, (_, i) => {
  const options = {};
  for (const key of variantKeys) {
    if (random(3) === 0) options[key] = times(1 + random(4), () => properties[key].items.enum[random(properties[key].items.enum.length)]);
  }
  for (const key of colorKeys) if (random(3) === 0) options[key] = times(random(4), color);
  for (const key of probabilityKeys) if (random(2) === 0) options[key] = random(101);
  if (random(3) === 0) options.backgroundColor = times(random(5), color);
  if (random(3) === 0) options.backgroundType = times(random(3), () => ["solid", "gradientLinear"][random(2)]);
  if (random(3) === 0) options.backgroundRotation = times(random(4), () => random(721) - 360);
  if (random(4) === 0) options.scale = random(201);
  if (random(4) === 0) options.rotate = random(361);
  if (random(4) === 0) options.radius = random(51);
  if (random(4) === 0) options.translateX = random(201) - 100;
  if (random(4) === 0) options.translateY = random(201) - 100;
  if (random(4) === 0) options.flip = random(2) === 1;
  if (random(4) === 0) options.clip = random(2) === 1;
  if (random(4) === 0) options.size = 1 + random(512);
  add(`random${i}`, options);
});

// -- Elixir output ---------------------------------------------------------

const snake = (name) => name.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`);
const md5 = (text) => createHash("md5").update(text, "utf8").digest("hex");

function term(key, value) {
  if (!Array.isArray(value)) return JSON.stringify(value);
  const item = variantKeys.includes(key) ? (name) => `:${name}` : JSON.stringify;
  return `[${value.map(item).join(", ")}]`;
}

const lines = cases.map(([seed, options]) => {
  const avatar = createAvatar(lorelei, { seed, ...options });
  const opts = Object.entries(options).map(([key, value]) => `${snake(key)}: ${term(key, value)}`);
  return `  {${JSON.stringify(seed)}, [${opts.join(", ")}], "${md5(avatar.toString())}", "${md5(avatar.toDataUri())}"}`;
});

writeFileSync(
  join(root, "test", "fixtures", "upstream.terms"),
  `# Generated from @dicebear/core ${version("@dicebear/core")} and @dicebear/lorelei ${version("@dicebear/lorelei")}
# by scripts/generate_fixtures.mjs. Do not edit.
#
# {seed, options, MD5 of the SVG, MD5 of the data URI}
[
${lines.join(",\n")}
]
`,
);

console.log(`${cases.length} fixtures`);
