// Turns the layouts written by tests/smoke into pictures with a browser. A close approximation of Roblox,
// The top 58 pixels are the strip Roblox keeps for its own buttons.
// good for spotting overlaps and cut-off text. Usage: node tests/preview.mjs <folder> [width] [height]
import fs from "fs";
import path from "path";
import { createRequire } from "module";
import { execSync } from "child_process";
const require = createRequire(execSync("npm root -g").toString().trim() + "/");
const { chromium } = require("playwright");
const [folder, W = 1280, H = 660] = [process.argv[2], +process.argv[3] || 1280, +process.argv[4] || 660];
const rgb = (c, a = 1) => `rgba(${c.map((v) => Math.round(v * 255)).join()},${a})`;
const kids = (n) => (Array.isArray(n.children) ? n.children : []); // Lune writes an empty list as {}
const kid = (n, c) => kids(n).find((k) => k.class === c);
const esc = (t) => t.replace(/&/g, "&amp;").replace(/</g, "&lt;");
const GUI = ["CanvasGroup", "Frame", "TextLabel", "TextButton", "ImageLabel", "ScrollingFrame"];
function draw(n, pw, ph, place) {
  if (!GUI.includes(n.class) || n.Visible === false) return "";
  const w = n.Size[0] * pw + n.Size[1], h = n.Size[2] * ph + n.Size[3];
  const [sw, sh] = place?.size ?? [w, h];
  let x = place ? place.x : n.Position[0] * pw + n.Position[1] - n.AnchorPoint[0] * sw;
  let y = place ? place.y : n.Position[2] * ph + n.Position[3] - n.AnchorPoint[1] * sh;
  const corner = kid(n, "UICorner"), stroke = kid(n, "UIStroke"), grad = kid(n, "UIGradient"), scale = kid(n, "UIScale");
  let css = `left:${x}px;top:${y}px;width:${sw}px;height:${sh}px;z-index:${n.ZIndex ?? 1};`;
  if (corner) css += `border-radius:${corner.CornerRadius[0] * Math.min(sw, sh) + corner.CornerRadius[1]}px;`;
  const alpha = 1 - (n.BackgroundTransparency ?? 0);
  if (alpha > 0) {
    const mul = (s) => rgb(n.BackgroundColor3.map((v, i) => v * s[i]), alpha);
    const fade = grad?.Fade?.some((k) => k[1] > 0) && grad.Fade;
    css += fade ? `background:linear-gradient(${(grad.Rotation ?? 0) + 90}deg,${fade.map((k) => rgb(n.BackgroundColor3, 1 - k[1]) + " " + k[0] * 100 + "%").join()});` : grad ? `background:linear-gradient(${(grad.Rotation ?? 0) + 90}deg,${grad.Stops.map(mul).join()});` : `background:${rgb(n.BackgroundColor3, alpha)};`;
  }
  if (stroke) css += `box-shadow:0 0 0 ${stroke.Thickness}px ${rgb(stroke.Color, 1 - (stroke.Transparency ?? 0))};`;
  if (scale && scale.Scale !== 1) css += `transform:scale(${scale.Scale});transform-origin:${n.AnchorPoint[0] * 100}% ${n.AnchorPoint[1] * 100}%;`;
  if (n.Rotation) css += `transform:rotate(${n.Rotation}deg);`;
  if (n.ClipsDescendants || n.class === "ScrollingFrame") css += "overflow:hidden;";
  let inner = "";
  if (n.Text) {
    const weight = { GothamBlack: 900, GothamBold: 700 }[n.Font] ?? 500;
    const justify = { Left: "flex-start", Right: "flex-end" }[n.Align] ?? "center";
    inner += `<div class="t" style="justify-content:${justify};font-size:${n.TextSize * 0.86}px;font-weight:${weight};color:${rgb(n.TextColor3, 1 - (n.TextTransparency ?? 0))}"><span style="${n.Wrapped ? "" : "white-space:nowrap;"}overflow:hidden;text-overflow:ellipsis;max-width:100%">${esc(n.Text)}</span></div>`;
  }
  const list = kid(n, "UIListLayout"), grid = kid(n, "UIGridLayout"), pad = kid(n, "UIPadding");
  const items = kids(n).filter((k) => GUI.includes(k.class) && k.Visible !== false);
  if (list || grid) items.sort((a, b) => a.LayoutOrder - b.LayoutOrder);
  const total = list ? items.reduce((a, k) => a + k.Size[2] * sh + k.Size[3] + list.Padding[1], -list.Padding[1]) : 0;
  let cy = list?.Bottom ? sh - total : pad?.PaddingTop?.[1] ?? 0, cx = pad?.PaddingLeft?.[1] ?? 0;
  const left = cx;
  for (const k of items) {
    if (list) {
      inner += draw(k, sw, sh, { x: 0, y: cy });
      cy += k.Size[2] * sh + k.Size[3] + list.Padding[1];
    } else if (grid) {
      const [cw, ch] = [grid.CellSize[1], grid.CellSize[3]];
      if (cx + cw > sw) { cx = left; cy += ch + grid.CellPadding[3]; }
      inner += draw(k, sw, sh, { x: cx, y: cy, size: [cw, ch] });
      cx += cw + grid.CellPadding[1];
    } else inner += draw(k, sw, sh);
  }
  return `<div style="${css}">${inner}</div>`;
}
const browser = await chromium.launch();
const page = await browser.newPage({ viewport: { width: W, height: H + 58 } });
for (const file of fs.readdirSync(folder).filter((f) => f.endsWith(".json"))) {
  const gui = JSON.parse(fs.readFileSync(path.join(folder, file)));
  const body = gui.children.map((c) => draw(c, W, H)).join("");
  await page.setContent(`<style>body{margin:0;background:linear-gradient(#8fc7ee,#cfe6f2 45%,#6aa85c 46%,#4f8a45)}div{position:absolute;box-sizing:border-box}.t{inset:0;display:flex;align-items:center;font-family:Montserrat,"DejaVu Sans",Arial,sans-serif}</style><div style="left:0;top:58px;width:${W}px;height:${H}px">${body}</div>`);
  await page.screenshot({ path: path.join(folder, file.replace(".json", ".png")) });
}
await browser.close();
