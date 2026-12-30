# Zeigt die Anzeige aus fotos.json als Bilder: python3 anzeige.py fotos.json ORDNER
import json, sys, html
from playwright.sync_api import sync_playwright
d = json.load(open(sys.argv[1]))["ui"]
W, H, TOP = 1280, 720, 58
def node(e, pw, ph):
    w, h = e["s"][0] * pw + e["s"][1], e["s"][2] * ph + e["s"][3]
    x, y = e["p"][0] * pw + e["p"][1] - e["a"][0] * w, e["p"][2] * ph + e["p"][3] - e["a"][1] * h
    r = int(e["bg"][1:3], 16), int(e["bg"][3:5], 16), int(e["bg"][5:7], 16)
    st = f"position:absolute;box-sizing:border-box;left:{x}px;top:{y}px;width:{w}px;height:{h}px;background:rgba({r[0]},{r[1]},{r[2]},{1-e['bt']});z-index:{e['z']};border-radius:{e.get('rad',0)}px;"
    if e["r"]: st += f"transform:rotate({e['r']}deg);"
    if e.get("st"): st += f"outline:{e['st'][1]}px solid {e['st'][0]};"
    if e["c"] == "ScrollingFrame": st += "overflow:hidden;"
    inner = "".join(node(k, w, h) for k in e["k"])
    if e.get("list"): inner = f"<div style='display:flex;flex-direction:column;align-items:center;gap:6px'>" + "".join(f"<div style='background:#0d0e22dd;color:{k.get('tc','#fff')};font-size:{k.get('ts',20)}px;padding:6px 18px;border-radius:12px;font-weight:700'>{html.escape(k.get('t',''))}</div>" for k in e["k"]) + "</div>"
    t = ""
    if "t" in e and e["t"]:
        al = {"Left": "flex-start", "Center": "center", "Right": "flex-end"}[e["al"]]
        ts = min(e["ts"], e.get("max", 999)) if not e.get("max") else e["max"] * .95
        t = f"<div style='position:absolute;inset:0;display:flex;align-items:center;justify-content:{al};text-align:{ {'Left':'left','Center':'center','Right':'right'}[e['al']] };color:{e['tc']};font-size:{ts*.86}px;font-weight:{800 if e.get('b') else 500};line-height:1.08'><span>{html.escape(e['t'])}</span></div>"
    if e.get("model"): t += "<div style='position:absolute;inset:12%;border-radius:12px;background:radial-gradient(circle at 40% 35%,#8f6be0,#3b2a78)'></div>"
    return f"<div style='{st}'>{t}{inner}</div>"
with sync_playwright() as p:
    b = p.chromium.launch(executable_path="/opt/pw-browsers/chromium", args=["--no-sandbox"])
    pg = b.new_page(viewport={"width": W, "height": H}, device_scale_factor=2 if any(u.get("w", 1280) < 1000 for u in d.values()) else 1)
    for n, u in d.items():
        k = u["k"]; W, H = u.get("w", 1280), u.get("h", 720); TOP = 36 if W < 1000 else 58; pg.set_viewport_size({"width": int(W), "height": int(H)})
        body = "".join(node(e, W / k, (H - TOP) / k) for e in u["list"])
        pg.set_content(f"<body style='margin:0;background:#3a3560;font-family:Nunito,Arial,sans-serif;overflow:hidden'><div style='position:absolute;left:0;top:{TOP}px;transform:scale({k});transform-origin:0 0'>{body}</div></body>")
        pg.screenshot(path=f"{sys.argv[2]}/ui_{n}.png")
