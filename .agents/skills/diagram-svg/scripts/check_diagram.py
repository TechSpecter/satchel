#!/usr/bin/env python3
"""Check a diagram-svg HTML file. Usage: python3 -I check_diagram.py FILE.html
Prints ERROR/WARN lines, then OK or FAILED. Exit 0 only when there are no errors.
Standard library only; no network."""
import re
import sys
import xml.etree.ElementTree as ET

NS = "{http://www.w3.org/2000/svg}"


def boxes(svg):
    """(label, x, y, w, h) for every <g class="node" transform="translate(x,y)"> with a rect."""
    out = []
    for g in svg.iter(NS + "g"):
        if "node" not in g.get("class", "").split():
            continue
        m = re.match(r"\s*translate\(\s*(-?[\d.]+)[ ,]+(-?[\d.]+)\s*\)", g.get("transform", ""))
        r = g.find(NS + "rect")
        label = " ".join(t.text or "" for t in g.iter(NS + "text")).strip()
        if not m or r is None:
            out.append((label or "?", None, None, None, None))
            continue
        out.append((label, float(m[1]), float(m[2]), float(r.get("width", 0)), float(r.get("height", 0))))
    return out


def main(path):
    errs, warns = [], []
    html = open(path, encoding="utf-8").read()
    if re.search(r"<script\b", html, re.I):
        errs.append("contains <script>; animate with SVG animateMotion only")
    ext = [u for u in re.findall(r"""(?:href|src|url\()\s*=?\s*["']?(https?://[^"')\s>]+)""", html)
           if not u.startswith("http://www.w3.org/")]
    if ext:
        errs.append(f"external reference(s): {ext[:3]}")
    t = re.search(r"<title>(.*?)</title>", html, re.S)
    if not t or not t[1].strip():
        errs.append("missing <title> in <head>")
    if 'class="legend"' not in html:
        errs.append('missing legend (element with class="legend")')
    m = re.search(r"<svg\b.*?</svg>", html, re.S)
    if not m:
        errs.append("no inline <svg>")
        return report(errs, warns)
    try:
        svg = ET.fromstring(m[0])
    except ET.ParseError as e:
        errs.append(f"SVG is not well-formed XML: {e}")
        return report(errs, warns)
    vb = [float(v) for v in svg.get("viewBox", "").replace(",", " ").split()] or None
    if not vb or len(vb) != 4:
        errs.append("svg needs a viewBox")
    nodes = boxes(svg)
    if not nodes:
        errs.append('no nodes (<g class="node" transform="translate(x,y)"><rect .../>)')
    if len(nodes) > 15:
        warns.append(f"{len(nodes)} nodes; split into smaller diagrams (aim for 5-15)")
    for label, x, y, w, h in nodes:
        if x is None:
            errs.append(f"node '{label}' needs transform=translate(x,y) and a <rect>")
        elif not label:
            errs.append(f"unlabelled node at ({x:g},{y:g})")
        elif vb and len(vb) == 4 and (x < vb[0] or y < vb[1] or x + w > vb[0] + vb[2] or y + h > vb[1] + vb[3]):
            errs.append(f"node '{label}' lies outside the viewBox")
    placed = [n for n in nodes if n[1] is not None]
    for i, a in enumerate(placed):
        for b in placed[i + 1:]:
            if a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4]:
                errs.append(f"nodes overlap: '{a[0]}' and '{b[0]}'")
    steps = []
    for g in svg.iter(NS + "g"):
        if "step" in g.get("class", "").split():
            txt = "".join(g.itertext()).strip()
            if txt.isdigit():
                steps.append(int(txt))
            else:
                errs.append(f"step badge without a number: '{txt}'")
    if not steps:
        errs.append('no numbered steps (<g class="step">...<text>1</text></g>)')
    elif sorted(steps) != list(range(1, len(steps) + 1)):
        errs.append(f"steps must be numbered 1..n without gaps or repeats: {sorted(steps)}")
    flows = [p for p in svg.iter(NS + "path") if "flow" in p.get("class", "").split()]
    if len(flows) < len(steps):
        warns.append(f"{len(steps)} steps but only {len(flows)} flow arrows")
    if "static" not in svg.get("class", "").split():
        errs += motion(svg, html, flows, steps)
    return report(errs, warns)


def motion(svg, html, flows, steps):
    """Each step needs a labelled packet that travels along a flow, in a chain of animations that all start."""
    errs = []
    paths = {p.get("id") for p in flows if p.get("id")}
    begins, seen = {}, []
    for g in svg.iter(NS + "g"):
        if "packet" not in g.get("class", "").split():
            continue
        step = g.get("data-step", "")
        seen.append(step)
        if not "".join(t.text or "" for t in g.iter(NS + "text")).strip():
            errs.append(f"packet {step}: no label; name the data it carries")
        a = g.find(NS + "animateMotion")
        mp = a.find(NS + "mpath") if a is not None else None
        if mp is None:
            errs.append(f"packet {step}: needs <animateMotion> with an <mpath>")
            continue
        if mp.get("href", "").lstrip("#") not in paths:
            errs.append(f"packet {step}: mpath {mp.get('href')} is not the id of a flow path")
        if a.get("id") in begins or not a.get("id"):
            errs.append(f"packet {step}: animateMotion needs its own id")
        if not re.fullmatch(r"(\d*\.)?\d+s", a.get("dur", "")):
            errs.append(f"packet {step}: animateMotion needs a dur such as 1.5s")
        begins[a.get("id")] = a.get("begin", "0s")
    want = [str(n) for n in sorted(steps)]
    if sorted(seen, key=lambda s: (len(s), s)) != want:
        errs.append(f'data movement: need one <g class="packet" data-step="n"> per step {want}, found {seen}'
                    ' (or <svg class="static"> if nothing moves)')
    live = set()  # animations that start at a clock time, or after one that does
    while True:
        new = {i for i, b in begins.items() if i not in live and any(
            re.fullmatch(r"\d*\.?\d+s", p.strip()) or p.strip().split(".")[0] in live for p in b.split(";"))}
        if not new:
            break
        live |= new
    dead = [i for i in begins if i not in live]
    if dead:
        errs.append(f"animation(s) never start, check their begin: {dead}")
    if begins and not any(".end" in b and re.search(r"(^|;)\s*\d*\.?\d+s", b) for b in begins.values()):
        errs.append('the movement plays once; give the first animation begin="0s;<last id>.end+1.5s"')
    if 'id="motion"' not in html or "prefers-reduced-motion" not in html:
        errs.append("keep the template's motion switch and prefers-reduced-motion rule")
    return errs


def report(errs, warns):
    for w in warns:
        print("WARN:", w)
    for e in errs:
        print("ERROR:", e)
    print("FAILED" if errs else "OK")
    return 1 if errs else 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: python3 -I check_diagram.py FILE.html")
    sys.exit(main(sys.argv[1]))
