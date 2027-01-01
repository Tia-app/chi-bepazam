import { readFile, access } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const html = await readFile(resolve(root, "index.html"), "utf8");
const manifest = await readFile(resolve(root, "manifest.webmanifest"), "utf8");
const sw = await readFile(resolve(root, "sw.js"), "utf8");

const required = [
  'lang="fa" dir="rtl"',
  'id="kitchen-scene"',
  'id="toolbox-open"',
  'id="favorites-list"',
  'id="shopping-list"',
  'id="plan-list"',
  'data-favorite-toggle',
  'data-shopping-add',
  'data-plan-add'
];
for (const token of required) {
  if (!html.includes(token)) throw new Error("Missing required app feature: " + token);
}

// Ignore template-generated ids that contain a JavaScript interpolation.
const ids = [...html.matchAll(/\bid="([^"]+)"/g)]
  .map(match => match[1])
  .filter(id => !id.includes("$" + "{"));
const duplicates = ids.filter((id, index) => ids.indexOf(id) !== index);
if (duplicates.length) throw new Error("Duplicate HTML ids: " + [...new Set(duplicates)].join(", "));

const scripts = [...html.matchAll(/<script\b[^>]*>([\s\S]*?)<\/script>/gi)]
  .map(match => match[1])
  .filter(code => code.trim());
scripts.forEach((code, index) => {
  try { new Function(code); }
  catch (error) {
    throw new Error("Inline JavaScript " + (index + 1) + " has a syntax error: " + error.message);
  }
});

const recipeStart = html.indexOf("const RAW_RECIPES");
if (recipeStart < 0) throw new Error("Recipe dataset not found.");
const recipeEnd = html.indexOf("/* ============================================================", recipeStart + 20);
const recipesSection = html.slice(recipeStart, recipeEnd < 0 ? undefined : recipeEnd);
const recipeCount = [...recipesSection.matchAll(/^\s*\["[a-z0-9-]+",\s*"/gm)].length;
if (recipeCount < 100) throw new Error("Recipe dataset unexpectedly small: " + recipeCount);

const parsedManifest = JSON.parse(manifest);
if (parsedManifest.lang !== "fa" || parsedManifest.dir !== "rtl" || parsedManifest.display !== "standalone") {
  throw new Error("PWA manifest metadata is invalid.");
}
if (!sw.includes("chi-bepazam-shell-v6")) throw new Error("Service worker cache version missing.");
await access(resolve(root, "assets/icon.svg"));
console.log("Checks passed. Recipes: " + recipeCount + "; inline scripts: " + scripts.length + ".");
