import { mkdir, copyFile, rm } from "node:fs/promises";
import { fileURLToPath } from "node:url";
import { dirname, resolve } from "node:path";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const dist = resolve(root, "dist");

await rm(dist, { recursive: true, force: true });
await mkdir(resolve(dist, "assets"), { recursive: true });

for (const file of ["index.html", "manifest.webmanifest", "sw.js"]) {
  await copyFile(resolve(root, file), resolve(dist, file));
}
await copyFile(resolve(root, "assets/icon.svg"), resolve(dist, "assets/icon.svg"));
console.log("Built the web app into dist/.");
