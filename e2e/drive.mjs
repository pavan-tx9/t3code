import { execFileSync as x, spawn } from "node:child_process";
import * as fs from "node:fs";
import { setTimeout as sleep } from "node:timers/promises";
import { chromium } from "playwright-core";
const { EV, FIXTURE, STATE, OUT } = process.env;
const ev = (...a) => x(EV, a.map(String), { encoding: "utf8" }).trim();
const log = (...a) => console.log(new Date().toISOString().slice(11, 23), ...a);
const until = async (what, f, ms = 30000) => {
  const end = Date.now() + ms; let last;
  while (Date.now() < end) { try { last = await f(); if (last) return last; } catch (e) { last = e.message; } await sleep(250); }
  throw new Error(`timed out: ${what} (${JSON.stringify(last)})`);
};
let page;
const browser = await until("app", async () => {
  const b = await chromium.connectOverCDP("http://127.0.0.1:9333");
  page = b.contexts().flatMap((c) => c.pages()).find((p) => p.url().startsWith("t3code"));
  if (page) return b; await b.close(); return null;
}, 900000);
log("attached", page.url());
const shot = (n) => page.screenshot({ path: `${OUT}/${n}.png` }).catch((e) => log("shot", n, e.message));
const images = () => page.evaluate(() => [...document.querySelectorAll("[data-chat-composer-expanded-image] img")].filter((i) => i.naturalWidth > 64).map((i) => ({ w: i.naturalWidth, h: i.naturalHeight })));
const toasts = () => page.evaluate(() => document.body.innerText.includes("Snapshot failed"));
const pendingFiles = () => (fs.existsSync(`${STATE}/snap-shots`) ? fs.readdirSync(`${STATE}/snap-shots`) : []);
let ok = true; const check = (n, c, d) => { ok &&= Boolean(c); log(c ? "PASS" : "FAIL", n, JSON.stringify(d ?? "")); };
let rec;
try {
  await until("shell", () => page.evaluate(() => document.querySelector("[contenteditable=true]") !== null), 90000).catch((e) => log(e.message));
  await sleep(4000); await shot("00-start"); log("url", page.url());
  log("state", JSON.stringify(await page.evaluate(() => window.desktopBridge.getSnapShotState())));
  const front = async () => { x("open", ["-a", FIXTURE]); await until("fixture front", () => ev("front") === "Fixture"); await sleep(700); };
  await front(); const [wx, wy, ww, wh] = ev("window", "Fixture").split(" ").map(Number); log("fixture window", wx, wy, ww, wh);
  rec = spawn("screencapture", ["-v", "-V", "75", `${OUT}/recording.mov`], { stdio: "inherit" }); await sleep(2500);

  log("--- window (default)"); await front(); ev("chord");
  const one = await until("window attachment", async () => { const i = await images(); return i.length === 1 && i; });
  check("Window default attaches the whole fixture window", Math.abs(one[0].w - ww) <= 2 && Math.abs(one[0].h - wh) <= 2, { image: one[0], window: [ww, wh] });
  await sleep(1500); await shot("01-window-default");

  log("--- switch to Region in Settings"); const draft = page.url();
  await page.goto(new URL("/settings/snap-shot", draft).href); await page.getByLabel("Capture area").click({ timeout: 20000 });
  await sleep(600); await shot("02-settings-menu"); await page.getByRole("option", { name: "Region" }).click(); await sleep(1200); await shot("03-settings-region");
  await page.goto(draft); await until("draft back", async () => (await images()).length === 1); await sleep(1000);

  log("--- region select"); await front(); ev("chord"); await sleep(1800);
  const r = [wx + 50, wy + (wh - 330) + 50, wx + 450, wy + (wh - 330) + 200]; ev("drag", ...r);
  const two = await until("region attachment", async () => { const i = await images(); return i.length === 2 && i; });
  const scale = Number(/x([\d.]+)/.exec(ev("preflight"))[1]);
  check("Region attaches only the dragged area", Math.abs(two[1].w - 400 * scale) <= 3 && Math.abs(two[1].h - 150 * scale) <= 3, { image: two[1], dragged: [400, 150], scale });
  check("Region capture brings T3 Code forward", ev("front") !== "Fixture", ev("front"));
  await sleep(1500); await shot("04-region-in-draft");
  await page.locator("[data-chat-composer-expanded-image] img").last().click().catch(() => {}); await sleep(1000); await shot("05-region-expanded"); await page.keyboard.press("Escape"); await sleep(600);

  log("--- region cancel"); await front(); ev("chord"); await sleep(1800); ev("esc"); await sleep(4000);
  const after = await images();
  check("Esc leaves the draft unchanged", after.length === 2, after);
  check("Esc shows no failure toast", !(await toasts()));
  check("Esc leaves the other app in front", ev("front") === "Fixture", ev("front"));
  check("Esc leaves no files behind", pendingFiles().length === 0, pendingFiles());
  await shot("06-after-cancel");

  log("--- region works again after a cancel"); ev("chord"); await sleep(1800); ev("drag", ...r);
  const three = await until("second region attachment", async () => { const i = await images(); return i.length === 3 && i; });
  check("Region works again after a cancel", true, three[2]); await sleep(1500); await shot("07-region-again");
  log("state", JSON.stringify(await page.evaluate(() => window.desktopBridge.getSnapShotState())));
} catch (e) { ok = false; log("ERROR", e.message); await shot("error"); x("screencapture", ["-x", `${OUT}/error-screen.png`]); log("images", JSON.stringify(await images().catch(() => null)), "files", pendingFiles(), "url", page.url()); }
if (rec) { log("waiting for the recording"); await Promise.race([new Promise((r) => (rec.exitCode === null ? rec.on("exit", r) : r())), sleep(80000)]); }
log(ok ? "ALL PASS" : "FAILED"); process.exit(ok ? 0 : 1);
