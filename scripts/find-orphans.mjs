import fs from "node:fs";
import path from "node:path";
const dist = "dist";
const htmlFiles = [];
function walk(dir) {
  for (const f of fs.readdirSync(dir)) {
    const p = path.join(dir, f);
    const st = fs.statSync(p);
    if (st.isDirectory()) walk(p);
    else if (f.endsWith(".html")) htmlFiles.push(p);
  }
}
walk(dist);
function fileToRoute(file) {
  const rel = path.relative(dist, file).split(path.sep).join("/");
  if (rel === "index.html") return "/";
  if (rel.endsWith("/index.html")) return "/" + rel.slice(0, -"index.html".length);
  if (rel.endsWith(".html")) return "/" + rel.slice(0, -".html".length) + "/";
  return "/" + rel;
}
function normalize(u) {
  u = u.split("#")[0].split("?")[0];
  if (!u.startsWith("/")) return null;
  const last = u.split("/").pop() || "";
  if (last.includes(".")) return u;
  if (!u.endsWith("/")) u += "/";
  return u;
}
const routes = new Set();
for (const f of htmlFiles) routes.add(fileToRoute(f));
const linked = new Set();
const skip = ["/admin", "/_astro", "/_", "/images/", "/favicon", "/styles/", "/scripts/"];
for (const f of htmlFiles) {
  const src = fs.readFileSync(f, "utf8");
  const re = /href=["\x27](\/[^"\x27#?]*)/g;
  let m;
  while ((m = re.exec(src))) {
    const u = normalize(m[1]);
    if (!u) continue;
    if (skip.some(s => u.startsWith(s))) continue;
    linked.add(u);
  }
}
const orphans = [...routes]
  .filter(r => r !== "/")
  .filter(r => !linked.has(r))
  .filter(r => !r.startsWith("/admin") && !r.startsWith("/_"))
  .filter(r => !r.startsWith("/404"))
  .sort();
console.log("Routes: " + routes.size);
console.log("Linked: " + linked.size);
console.log("Orphans: " + orphans.length);
if (orphans.length === 0) {
  console.log("OK - no orphaned pages");
} else {
  console.log("Orphaned pages with no internal href:");
  for (const r of orphans) console.log("  " + r);
}