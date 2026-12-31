# helium-fans-web: a page to switch helium's fans between the curve and a
# fixed speed (fans.nix). It only writes the mode file; helium-fans reads it
# and reports back in its status file.
#
# usage: helium-fans-web PORT MODE_FILE STATUS_FILE
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs

PORT = int(sys.argv[1])
MODE_FILE = sys.argv[2]
STATUS_FILE = sys.argv[3]
MIN_PCT = 20

PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>helium fans</title>
<style>
  :root { color-scheme: dark; --bg: #0f172a; --card: #1e293b; --line: #334155;
          --text: #e2e8f0; --dim: #94a3b8; --accent: #38bdf8; --hot: #f97316; }
  * { box-sizing: border-box; }
  body { margin: 0; font: 15px/1.4 system-ui, sans-serif; background: var(--bg);
         color: var(--text); display: flex; justify-content: center; padding: 24px; }
  main { width: 100%; max-width: 560px; display: grid; gap: 16px; }
  h1 { margin: 0; font-size: 20px; font-weight: 600; }
  section { background: var(--card); border-radius: 10px; padding: 16px; }
  .stats { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
  .stat b { display: block; font-size: 20px; font-variant-numeric: tabular-nums; }
  .stat span { color: var(--dim); font-size: 12px; }
  .modes { display: flex; gap: 8px; margin-bottom: 14px; }
  .modes button { flex: 1; padding: 10px; border-radius: 8px; border: 1px solid var(--line);
                  background: transparent; color: var(--text); font: inherit; cursor: pointer; }
  .modes button.on { background: var(--accent); border-color: var(--accent); color: #0f172a; font-weight: 600; }
  .manual { display: flex; align-items: center; gap: 12px; }
  .manual input { flex: 1; accent-color: var(--accent); }
  .manual output { width: 48px; text-align: right; font-variant-numeric: tabular-nums; }
  .note { color: var(--dim); font-size: 12px; margin: 10px 0 0; }
  .off { opacity: .4; }
  svg { width: 100%; height: auto; display: block; }
  svg text { fill: var(--dim); font-size: 10px; }
</style>
</head>
<body>
<main>
  <h1>helium fans</h1>
  <section class="stats">
    <div class="stat"><b id="pwm">–</b><span>fan speed</span></div>
    <div class="stat"><b id="rpm">–</b><span>fan1 rpm</span></div>
    <div class="stat"><b id="cpu">–</b><span>CPU die</span></div>
    <div class="stat"><b id="disk">–</b><span>hottest disk</span></div>
  </section>
  <section>
    <div class="modes">
      <button id="auto">Curve</button>
      <button id="man">Manual</button>
    </div>
    <div class="manual" id="manualrow">
      <input type="range" id="pct" min="%MIN%" max="100" step="1">
      <output id="pctout"></output>
    </div>
    <p class="note" id="note"></p>
  </section>
  <section>
    <svg id="chart" viewBox="0 0 320 170" role="img" aria-label="CPU fan curve"></svg>
    <p class="note">The CPU curve: 35% up to 68 °C, full speed from 85 °C, from the
    30 s average of the die temperature. The system and disk sensors have curves of
    their own; the fastest one wins.</p>
  </section>
</main>
<script>
const $ = id => document.getElementById(id);
const pct = pwm => Math.round(pwm * 100 / 255);
let mode = null, dragging = false;

// The CPU curve from fans.nix: pwm 90 to 68 °C, 255 from 85 °C.
const T0 = 40, T1 = 95, LOW = 68, HIGH = 85, MIN = 90;
const X = t => 30 + (t - T0) * 280 / (T1 - T0), Y = p => 150 - p * 140 / 100;

function chart(s) {
  const pts = [[T0, pct(MIN)], [LOW, pct(MIN)], [HIGH, 100], [T1, 100]];
  let g = '';
  for (let p = 0; p <= 100; p += 25)
    g += `<line x1="30" x2="310" y1="${Y(p)}" y2="${Y(p)}" stroke="#334155"/>` +
         `<text x="24" y="${Y(p) + 3}" text-anchor="end">${p}%</text>`;
  for (let t = 40; t <= 90; t += 10)
    g += `<text x="${X(t)}" y="164" text-anchor="middle">${t}°</text>`;
  g += `<polyline fill="none" stroke="#38bdf8" stroke-width="2" points="${
        pts.map(([t, p]) => X(t) + ',' + Y(p)).join(' ')}"/>`;
  if (s) {
    const t = Math.min(T1, Math.max(T0, s.cpu));
    if (s.mode !== 'auto')
      g += `<line x1="30" x2="310" y1="${Y(pct(s.pwm))}" y2="${Y(pct(s.pwm))}" stroke="#f97316" stroke-dasharray="4 3"/>`;
    g += `<circle cx="${X(t)}" cy="${Y(pct(s.pwm))}" r="5" fill="#f97316"/>`;
  }
  $('chart').innerHTML = g;
}

function show(s) {
  mode = s.mode;
  $('pwm').textContent = pct(s.pwm) + '%';
  $('rpm').textContent = s.fan1;
  $('cpu').textContent = s.cpu + ' °C';
  $('disk').textContent = s.disk + ' °C';
  $('auto').classList.toggle('on', s.mode === 'auto');
  $('man').classList.toggle('on', s.mode !== 'auto');
  $('manualrow').classList.toggle('off', s.mode === 'auto');
  if (!dragging) $('pct').value = s.mode === 'auto' ? pct(s.curve) : s.mode;
  $('pctout').textContent = $('pct').value + '%';
  $('note').textContent = s.mode === 'auto'
    ? 'Following the curve.'
    : s.pwm > Math.round(s.mode * 255 / 100)
      ? 'Manual, but a sensor is past its full-speed point, so the fans run at full speed.'
      : `Manual: fixed at ${s.mode}%. If any sensor reaches its full-speed point, the fans go to full speed anyway.`;
  chart(s);
}

async function refresh() {
  try { show(await (await fetch('status.json', {cache: 'no-store'})).json()); }
  catch { $('note').textContent = 'helium-fans is not reporting.'; }
}

async function set(m) {
  await fetch('mode', {method: 'POST', body: new URLSearchParams({mode: m})});
  setTimeout(refresh, 300);
}

$('auto').onclick = () => set('auto');
$('man').onclick = () => set($('pct').value);
$('pct').oninput = () => { dragging = true; $('pctout').textContent = $('pct').value + '%'; };
$('pct').onchange = () => { dragging = false; set($('pct').value); };
chart(null);
refresh();
setInterval(refresh, 5000);
</script>
</body>
</html>
""".replace("%MIN%", str(MIN_PCT)).encode()


def read_mode():
    try:
        m = open(MODE_FILE).read().strip()
    except FileNotFoundError:
        return "auto"
    return m if m == "auto" or m.isdigit() else "auto"


class Handler(BaseHTTPRequestHandler):
    def send(self, code, body, kind):
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/":
            self.send(200, PAGE, "text/html; charset=utf-8")
        elif self.path == "/status.json":
            try:
                status = json.load(open(STATUS_FILE))
            except (OSError, ValueError):
                self.send(503, b'{"error":"no status"}', "application/json")
                return
            status["mode"] = read_mode()
            self.send(200, json.dumps(status).encode(), "application/json")
        else:
            self.send(404, b"not found", "text/plain")

    def do_POST(self):
        if self.path != "/mode":
            self.send(404, b"not found", "text/plain")
            return
        length = int(self.headers.get("Content-Length", 0))
        form = parse_qs(self.rfile.read(min(length, 1024)).decode())
        m = form.get("mode", [""])[0]
        if m != "auto":
            if not m.isdigit():
                self.send(400, b"mode: auto or a percentage", "text/plain")
                return
            m = str(max(MIN_PCT, min(100, int(m))))
        tmp = MODE_FILE + ".tmp"
        with open(tmp, "w") as f:
            f.write(m + "\n")
        os.replace(tmp, MODE_FILE)
        self.send(200, m.encode(), "text/plain")

    def log_message(self, *args):
        pass


ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
