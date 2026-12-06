#!/usr/bin/env node
/**
 * Generates the Elixir component modules from the @dicebear/lorelei package.
 *
 * Each upstream component is a function of the selected components and
 * colors that returns an SVG string. It is called here with placeholders, and
 * the result is written as an Elixir function that returns iodata.
 *
 * Usage:
 *
 *   npm install --no-save @dicebear/core@9.4.3 @dicebear/lorelei@9.4.2
 *   node scripts/extract_svg_data.mjs
 *   mix format
 */

import { readFileSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import * as upstream from "../node_modules/@dicebear/lorelei/lib/components/index.js";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const outputDir = join(root, "lib", "dicebear_lorelei", "components");
const { version } = JSON.parse(
  readFileSync(join(root, "node_modules", "@dicebear", "lorelei", "package.json"), "utf8"),
);

const placeholder = /__(COLOR|COMPONENT)_([a-zA-Z0-9]+)__/;

const colors = new Proxy({}, { get: (_, name) => `__COLOR_${name}__` });
const components = new Proxy({}, {
  get: (_, name) => ({ name, value: () => `__COMPONENT_${name}__` }),
});

const snake = (name) => name.replace(/[A-Z]/g, (letter) => `_${letter.toLowerCase()}`);
const pascal = (name) => name[0].toUpperCase() + name.slice(1);
const literal = (text) => JSON.stringify(text).replace(/#\{/g, "\\#{");

function clause(variant, render) {
  // With a capture group, `split` keeps the placeholders: text, kind, name, text…
  const parts = render(components, colors).split(placeholder);
  const items = [];

  for (let i = 0; i < parts.length; i += 3) {
    if (parts[i] !== "") items.push(literal(parts[i]));
    if (parts[i + 1] === "COLOR") items.push(`colors.${snake(parts[i + 2])}`);
    if (parts[i + 1] === "COMPONENT") {
      items.push(`Components.render(components, :${snake(parts[i + 2])}, colors)`);
    }
  }

  const nested = parts.includes("COMPONENT");

  return `  def svg(:${variant}, ${nested ? "" : "_"}components, colors) do
    [
      ${items.join(",\n      ")}
    ]
  end`;
}

for (const [name, variants] of Object.entries(upstream)) {
  const clauses = Object.entries(variants).map(([variant, render]) => clause(variant, render));
  const alias = clauses.some((text) => text.includes("Components.render("))
    ? "\n  alias DicebearLorelei.Components\n"
    : "";

  writeFileSync(join(outputDir, `${snake(name)}.ex`), `defmodule DicebearLorelei.Components.${pascal(name)} do
  @moduledoc false

  # Generated from @dicebear/lorelei ${version} by scripts/extract_svg_data.mjs.
  # Do not edit.
${alias}
  @spec svg(atom(), map(), map()) :: iodata()
${clauses.join("\n\n")}
end
`);

  console.log(`${snake(name)}.ex: ${clauses.length} variants`);
}
