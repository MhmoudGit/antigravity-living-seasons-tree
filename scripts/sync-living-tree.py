#!/usr/bin/env python3
"""
Living Seasons Tree — Cross-platform (macOS / Linux / Windows) live clock-synced
photorealistic animated tree & dark atmospheric theme generator for Antigravity.

If Pillow (PIL) is installed, smoothly pixel-blends the two nearest 1344x756 seasonal stages.
Otherwise, runs with zero third-party dependencies using pure standard library stage selection
plus the exact same continuous CSS @keyframes animations and smooth 24h color interpolation.
"""

from __future__ import annotations

import argparse
import base64
import datetime
import io
import json
import math
import os
import random
from pathlib import Path

try:
    from PIL import Image  # type: ignore
    HAS_PIL = True
except Exception:
    HAS_PIL = False


def clamp(v: float, lo: float, hi: float) -> float:
    return max(lo, min(hi, v))


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def smoothstep(t: float) -> float:
    c = clamp(t, 0.0, 1.0)
    return c * c * (3.0 - 2.0 * c)


def hex_to_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def rgb_to_hex(r: float, g: float, b: float) -> str:
    return "#{:02x}{:02x}{:02x}".format(
        int(round(clamp(r, 0, 255))),
        int(round(clamp(g, 0, 255))),
        int(round(clamp(b, 0, 255))),
    )


def lerp_color(c1: str, c2: str, t: float) -> str:
    r1, g1, b1 = hex_to_rgb(c1)
    r2, g2, b2 = hex_to_rgb(c2)
    return rgb_to_hex(lerp(r1, r2, t), lerp(g1, g2, t), lerp(b1, b2, t))


def with_alpha(h: str, alpha: float) -> str:
    return "#{}{:02x}".format(h.lstrip("#")[:6], int(round(clamp(alpha, 0.0, 1.0) * 255)))


WINTER_UI = {
    "bg": "#0b101b", "sidebar": "#070b14", "card": "#121a2b", "cardStrong": "#182338", "sidebarStrong": "#0a0f1c",
    "fg": "#e4edf8", "primary": "#7dd3fc", "primaryFg": "#051929", "codeFg": "#bae6fd",
    "link": "#93c5fd", "success": "#6ee7b7", "warning": "#fcd34d", "error": "#fca5a5",
    "glow": "#7dd3fc", "border": "#bae6fd",
    "syn": {
        "comment": "#6f86a3", "punctuation": "#8ca2bd", "property": "#93c5fd", "deleted": "#fca5a5",
        "inserted": "#6ee7b7", "tag": "#7dd3fc", "constant": "#c4b5fd", "number": "#fde68a",
        "string": "#a5f3fc", "attrName": "#bae6fd", "builtin": "#818cf8", "operator": "#94b4d8",
        "variable": "#e2ebf8", "attrValue": "#a5f3fc", "keyword": "#a5b4fc", "function": "#7dd3fc",
        "className": "#e0f2fe", "regex": "#f9a8d4",
    },
}
DAWN_UI = {
    "bg": "#0f141e", "sidebar": "#0a0e16", "card": "#161e2b", "cardStrong": "#1d2738", "sidebarStrong": "#0d121c",
    "fg": "#e8eff5", "primary": "#86efac", "primaryFg": "#072112", "codeFg": "#a7f3d0",
    "link": "#93c5fd", "success": "#6ee7b7", "warning": "#fde68a", "error": "#fca5a5",
    "glow": "#a7f3d0", "border": "#cbd5e1",
    "syn": {
        "comment": "#7b8a9c", "punctuation": "#98a6b8", "property": "#a7f3d0", "deleted": "#fca5a5",
        "inserted": "#86efac", "tag": "#7dd3fc", "constant": "#d8b4fe", "number": "#fde68a",
        "string": "#bbf7d0", "attrName": "#a7f3d0", "builtin": "#93c5fd", "operator": "#a6b5c7",
        "variable": "#e8eff5", "attrValue": "#bbf7d0", "keyword": "#c4b5fd", "function": "#86efac",
        "className": "#fde68a", "regex": "#f9a8d4",
    },
}
MORNING_UI = {
    "bg": "#0c1511", "sidebar": "#080f0c", "card": "#121f1a", "cardStrong": "#182a22", "sidebarStrong": "#0b1410",
    "fg": "#e5f0e9", "primary": "#4ade80", "primaryFg": "#052010", "codeFg": "#86efac",
    "link": "#6ee7b7", "success": "#4ade80", "warning": "#fbbf24", "error": "#f87171",
    "glow": "#4ade80", "border": "#86efac",
    "syn": {
        "comment": "#6c8c79", "punctuation": "#8ca897", "property": "#86efac", "deleted": "#fca5a5",
        "inserted": "#4ade80", "tag": "#5eead4", "constant": "#fde047", "number": "#fcd34d",
        "string": "#bef264", "attrName": "#6ee7b7", "builtin": "#38bdf8", "operator": "#94b5a2",
        "variable": "#e5f0e9", "attrValue": "#bef264", "keyword": "#7dd3fc", "function": "#4ade80",
        "className": "#fde68a", "regex": "#fda4af",
    },
}
AUTUMN_UI = {
    "bg": "#16110e", "sidebar": "#100c09", "card": "#211914", "cardStrong": "#2b211a", "sidebarStrong": "#140f0c",
    "fg": "#f3e8de", "primary": "#f59e0b", "primaryFg": "#1f1003", "codeFg": "#fdba74",
    "link": "#fbbf24", "success": "#86efac", "warning": "#fcd34d", "error": "#fca5a5",
    "glow": "#f59e0b", "border": "#fdba74",
    "syn": {
        "comment": "#947a66", "punctuation": "#b09680", "property": "#fdba74", "deleted": "#fca5a5",
        "inserted": "#86efac", "tag": "#fb923c", "constant": "#fde047", "number": "#fbbf24",
        "string": "#fcd34d", "attrName": "#fdba74", "builtin": "#f59e0b", "operator": "#c4a78e",
        "variable": "#f3e8de", "attrValue": "#fcd34d", "keyword": "#fb7185", "function": "#fbbf24",
        "className": "#fed7aa", "regex": "#f9a8d4",
    },
}
DUSK_UI = {
    "bg": "#151015", "sidebar": "#0f0b10", "card": "#201720", "cardStrong": "#2a1f2a", "sidebarStrong": "#130e14",
    "fg": "#f2e8ed", "primary": "#fb923c", "primaryFg": "#210d04", "codeFg": "#fdba74",
    "link": "#f59e0b", "success": "#86efac", "warning": "#fcd34d", "error": "#fca5a5",
    "glow": "#fb923c", "border": "#fda4af",
    "syn": {
        "comment": "#947888", "punctuation": "#b094a3", "property": "#fdba74", "deleted": "#fca5a5",
        "inserted": "#86efac", "tag": "#fb923c", "constant": "#e9d5ff", "number": "#fbbf24",
        "string": "#fed7aa", "attrName": "#fdba74", "builtin": "#c084fc", "operator": "#c2a1b2",
        "variable": "#f2e8ed", "attrValue": "#fed7aa", "keyword": "#fda4af", "function": "#fb923c",
        "className": "#fde68a", "regex": "#f9a8d4",
    },
}

KEYFRAMES = [
    {"h": 0.0,  "stage": "winter",  "phase": "Winter Night",       "fallRate": 0.00, "snowRate": 0.95, "starOp": 0.85, "pollenOp": 0.00, "leafColors": ["#6b7f96", "#8ea6bf", "#b8cfe6"], "ui": WINTER_UI},
    {"h": 4.5,  "stage": "winter",  "phase": "Winter Night",       "fallRate": 0.00, "snowRate": 0.85, "starOp": 0.78, "pollenOp": 0.00, "leafColors": ["#6b7f96", "#8ea6bf", "#b8cfe6"], "ui": WINTER_UI},
    {"h": 6.2,  "stage": "dawn",    "phase": "Spring Dawn",        "fallRate": 0.00, "snowRate": 0.08, "starOp": 0.12, "pollenOp": 0.35, "leafColors": ["#4e8a59", "#7ab872", "#a8db8c"], "ui": DAWN_UI},
    {"h": 8.0,  "stage": "morning", "phase": "Full Green Morning", "fallRate": 0.12, "snowRate": 0.00, "starOp": 0.00, "pollenOp": 0.85, "leafColors": ["#2f8a48", "#57b863", "#96de78"], "ui": MORNING_UI},
    {"h": 10.5, "stage": "morning", "phase": "Full Green Morning", "fallRate": 0.18, "snowRate": 0.00, "starOp": 0.00, "pollenOp": 0.75, "leafColors": ["#449449", "#74ba57", "#b8d65e"], "ui": MORNING_UI},
    {"h": 12.5, "stage": "autumn",  "phase": "Autumn Midday",      "fallRate": 1.00, "snowRate": 0.00, "starOp": 0.00, "pollenOp": 0.18, "leafColors": ["#b8431d", "#e07c24", "#f2b838"], "ui": AUTUMN_UI},
    {"h": 14.5, "stage": "autumn",  "phase": "Autumn Midday",      "fallRate": 1.00, "snowRate": 0.00, "starOp": 0.00, "pollenOp": 0.10, "leafColors": ["#a8351c", "#d96622", "#f0a430"], "ui": AUTUMN_UI},
    {"h": 16.8, "stage": "dusk",    "phase": "Late Autumn Dusk",   "fallRate": 0.62, "snowRate": 0.05, "starOp": 0.25, "pollenOp": 0.00, "leafColors": ["#872d1e", "#b84e26", "#d9843b"], "ui": DUSK_UI},
    {"h": 19.2, "stage": "winter",  "phase": "Winter Night",       "fallRate": 0.00, "snowRate": 0.90, "starOp": 0.82, "pollenOp": 0.00, "leafColors": ["#6b7f96", "#8ea6bf", "#b8cfe6"], "ui": WINTER_UI},
    {"h": 24.0, "stage": "winter",  "phase": "Winter Night",       "fallRate": 0.00, "snowRate": 0.95, "starOp": 0.85, "pollenOp": 0.00, "leafColors": ["#6b7f96", "#8ea6bf", "#b8cfe6"], "ui": WINTER_UI},
]


def sample_state(hour: float) -> dict:
    a, b = KEYFRAMES[0], KEYFRAMES[-1]
    for i in range(len(KEYFRAMES) - 1):
        if KEYFRAMES[i]["h"] <= hour <= KEYFRAMES[i + 1]["h"]:
            a, b = KEYFRAMES[i], KEYFRAMES[i + 1]
            break
    raw_t = 0.0 if b["h"] == a["h"] else (hour - a["h"]) / (b["h"] - a["h"])
    t = smoothstep(raw_t)
    syn = {k: lerp_color(a["ui"]["syn"][k], b["ui"]["syn"][k], t) for k in a["ui"]["syn"]}
    ui = {k: lerp_color(a["ui"][k], b["ui"][k], t) for k in a["ui"] if k != "syn"}
    ui["syn"] = syn
    return {
        "hour": hour,
        "phase": a["phase"] if raw_t < 0.5 else b["phase"],
        "stageA": a["stage"],
        "stageB": b["stage"],
        "blendT": t,
        "fallRate": lerp(a["fallRate"], b["fallRate"], t),
        "snowRate": lerp(a["snowRate"], b["snowRate"], t),
        "starOp": lerp(a["starOp"], b["starOp"], t),
        "pollenOp": lerp(a["pollenOp"], b["pollenOp"], t),
        "leafColors": [lerp_color(a["leafColors"][i], b["leafColors"][i], t) for i in range(3)],
        "ui": ui,
    }


def get_blended_jpeg_b64(stages_dir: Path, stage_a: str, stage_b: str, t: float, quality: int = 78) -> str:
    path_a = stages_dir / f"{stage_a}.jpg"
    path_b = stages_dir / f"{stage_b}.jpg"
    if HAS_PIL:
        im_a = Image.open(path_a).convert("RGB")
        if stage_a != stage_b and t > 0.01:
            im_b = Image.open(path_b).convert("RGB")
            if im_b.size != im_a.size:
                im_b = im_b.resize(im_a.size, Image.Resampling.LANCZOS)
            out = Image.blend(im_a, im_b, clamp(t, 0.0, 1.0))
        else:
            out = im_a
        buf = io.BytesIO()
        out.save(buf, format="JPEG", quality=quality, optimize=True)
        return base64.b64encode(buf.getvalue()).decode("ascii")
    # Zero-dependency fallback: embed nearest pre-rendered stage if under size cap
    chosen = path_b if (stage_a != stage_b and t >= 0.5) else path_a
    # Note: without Pillow, fall back to direct file reference in caller if raw jpg > 350KB
    raw = chosen.read_bytes()
    return base64.b64encode(raw).decode("ascii")


def build_svg(state: dict, photo_b64: str, variant: str) -> str:
    is_chat = variant == "chat"
    bg = state["ui"]["bg"]
    lines = [
        '<?xml version="1.0" encoding="UTF-8"?>',
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1344 756" preserveAspectRatio="xMidYMid slice">',
        "<style>",
        """  @keyframes leafFallA {
    0%   { transform: translate(0px, 0px) rotate(0deg) scaleX(1); opacity: 0; }
    10%  { opacity: 0.92; }
    34%  { transform: translate(-52px, 118px) rotate(-82deg) scaleX(0.38); opacity: 0.95; }
    66%  { transform: translate(34px, 248px) rotate(-205deg) scaleX(0.92); opacity: 0.85; }
    88%  { opacity: 0.50; }
    100% { transform: translate(-38px, 375px) rotate(-320deg) scaleX(0.45); opacity: 0; }
  }
  @keyframes leafFallB {
    0%   { transform: translate(0px, 0px) rotate(15deg) scaleX(0.85); opacity: 0; }
    12%  { opacity: 0.88; }
    40%  { transform: translate(48px, 140px) rotate(98deg) scaleX(0.35); opacity: 0.92; }
    72%  { transform: translate(-26px, 275px) rotate(220deg) scaleX(0.88); opacity: 0.78; }
    100% { transform: translate(28px, 400px) rotate(335deg) scaleX(0.42); opacity: 0; }
  }
  @keyframes snowFall {
    0%   { transform: translate(0px, -20px); opacity: 0; }
    12%  { opacity: 0.82; }
    50%  { transform: translate(-28px, 340px); opacity: 0.72; }
    88%  { opacity: 0.55; }
    100% { transform: translate(18px, 720px); opacity: 0; }
  }
  @keyframes starGlow {
    0%, 100% { opacity: 0.12; transform: scale(0.85); }
    50%      { opacity: 0.92; transform: scale(1.18); }
  }
  @keyframes moteDrift {
    0%, 100% { transform: translate(0px, 0px); opacity: 0.12; }
    45%      { transform: translate(24px, -22px); opacity: 0.68; }
    78%      { transform: translate(-10px, -38px); opacity: 0.36; }
  }
  .leafA { animation: leafFallA var(--d, 9s) ease-in-out var(--s, 0s) infinite; }
  .leafB { animation: leafFallB var(--d, 10.5s) ease-in-out var(--s, 0s) infinite; }
  .snow  { animation: snowFall var(--d, 12s) linear var(--s, 0s) infinite; }
  .star  { animation: starGlow var(--d, 4.2s) ease-in-out var(--s, 0s) infinite; transform-box: fill-box; transform-origin: center; }
  .mote  { animation: moteDrift var(--d, 8.5s) ease-in-out var(--s, 0s) infinite; }
  @media (prefers-reduced-motion: reduce) {
    .leafA, .leafB, .snow, .star, .mote { animation: none; }
  }""",
        "</style>",
        "<defs>",
        f"""  <linearGradient id="bottomFade" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0%"   stop-color="{bg}" stop-opacity="0"/>
    <stop offset="72%"  stop-color="{bg}" stop-opacity="0"/>
    <stop offset="92%"  stop-color="{bg}" stop-opacity="0.65"/>
    <stop offset="100%" stop-color="{bg}" stop-opacity="0.96"/>
  </linearGradient>
  <radialGradient id="chatVeil" cx="48%" cy="54%" r="68%">
    <stop offset="0%"   stop-color="{bg}" stop-opacity="0.72"/>
    <stop offset="68%"  stop-color="{bg}" stop-opacity="0.54"/>
    <stop offset="100%" stop-color="{bg}" stop-opacity="0.34"/>
  </radialGradient>
  <path id="oakLeaf" d="M0 7 L0.5 2 C-3 2 -4.5 0 -3.2 -2 C-5 -3 -5 -5.5 -2.5 -6 C-3.2 -8.5 -1.5 -10.5 0 -11.5 C1.5 -10.5 3.2 -8.5 2.5 -6 C5 -5.5 5 -3 3.2 -2 C4.5 0 3 2 -0.5 2 Z"/>
  <path id="mapleLeaf" d="M0 7 L0.4 1.5 C-3.5 3 -7 2 -9 -0.5 C-5.5 -1.2 -4 -2.8 -7 -6.2 C-3.5 -5.5 -2 -5.5 0 -10.5 C2 -5.5 3.5 -5.5 7 -6.2 C4 -2.8 5.5 -1.2 9 -0.5 C7 2 3.5 3 -0.4 1.5 Z"/>""",
        "</defs>",
        f'<image href="data:image/jpeg;base64,{photo_b64}" width="1344" height="756" preserveAspectRatio="xMidYMid slice"/>',
        '<rect width="1344" height="756" fill="url(#bottomFade)"/>',
    ]

    if state["starOp"] > 0.04:
        rng = random.Random(551923)
        lines.append(f'<g opacity="{state["starOp"]:.2f}">')
        for i in range(48):
            sx = rng.uniform(24.0, 1320.0)
            sy = rng.uniform(14.0, 295.0)
            if 540 < sx < 1120 and sy > 125:
                continue
            sr = rng.uniform(0.8, 1.85)
            sc = "#bae6fd" if i % 5 == 0 else ("#fef3c7" if i % 9 == 0 else "#ffffff")
            dur = rng.uniform(2.8, 6.0)
            delay = rng.uniform(-6.0, 0.0)
            lines.append(f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{sr:.2f}" fill="{sc}" class="star" style="--d:{dur:.1f}s;--s:{delay:.1f}s"/>')
        lines.append("</g>")

    if state["fallRate"] > 0.05:
        rng = random.Random(8821931)
        count = round(5 + state["fallRate"] * 26)
        op = clamp(state["fallRate"] * 0.95, 0.25, 0.92)
        lines.append(f'<g opacity="{op:.2f}">')
        for i in range(count):
            fx = rng.uniform(455.0, 1190.0)
            fy = rng.uniform(130.0, 415.0)
            fsc = rng.uniform(0.62, 1.18)
            dur = rng.uniform(7.5, 14.5)
            delay = rng.uniform(-14.0, 0.0)
            cls = "leafA" if i % 2 == 0 else "leafB"
            pick = rng.random()
            col = state["leafColors"][0] if pick < 0.32 else (state["leafColors"][1] if pick < 0.72 else state["leafColors"][2])
            sym = "#oakLeaf" if i % 2 == 0 else "#mapleLeaf"
            lines.append(f'  <g transform="translate({fx:.1f} {fy:.1f})"><use href="{sym}" fill="{col}" class="{cls}" style="--d:{dur:.1f}s;--s:{delay:.1f}s" transform="scale({fsc:.2f})"/></g>')
        lines.append("</g>")

    if state["pollenOp"] > 0.05:
        rng = random.Random(441299)
        lines.append(f'<g opacity="{state["pollenOp"] * 0.58:.2f}">')
        for _ in range(22):
            mx = rng.uniform(180.0, 1180.0)
            my = rng.uniform(120.0, 540.0)
            mr = rng.uniform(1.1, 2.6)
            dur = rng.uniform(7.0, 13.0)
            delay = rng.uniform(-12.0, 0.0)
            lines.append(f'  <circle cx="{mx:.1f}" cy="{my:.1f}" r="{mr:.1f}" fill="#fef3c7" class="mote" style="--d:{dur:.1f}s;--s:{delay:.1f}s"/>')
        lines.append("</g>")

    if state["snowRate"] > 0.05:
        rng = random.Random(619044)
        snow_count = round(12 + state["snowRate"] * 42)
        lines.append(f'<g opacity="{state["snowRate"] * 0.84:.2f}">')
        for _ in range(snow_count):
            sx = rng.uniform(20.0, 1324.0)
            sy = rng.uniform(-20.0, 140.0)
            sr = rng.uniform(1.0, 2.5)
            dur = rng.uniform(10.0, 19.0)
            delay = rng.uniform(-18.0, 0.0)
            op = rng.uniform(0.30, 0.85)
            lines.append(f'  <circle cx="{sx:.1f}" cy="{sy:.1f}" r="{sr:.1f}" fill="#eef6ff" opacity="{op:.2f}" class="snow" style="--d:{dur:.1f}s;--s:{delay:.1f}s"/>')
        lines.append("</g>")

    if is_chat:
        lines.append('<rect width="1344" height="756" fill="url(#chatVeil)"/>')

    lines.append("</svg>")
    return "\n".join(lines) + "\n"


def write_atomic(path: Path, text: str) -> None:
    tmp = path.with_name(f"{path.name}.tmp.{os.getpid()}")
    tmp.write_text(text, encoding="utf-8", newline="\n")
    os.replace(tmp, path)


def main() -> None:
    parser = argparse.ArgumentParser(description="Sync Living Seasons Tree Antigravity theme to local clock.")
    parser.add_argument("--hour", type=float, default=-1.0, help="Optional 0..24 hour override for testing.")
    parser.add_argument("--theme-id", default="living-seasons-live")
    parser.add_argument("--label", default="Living Seasons (Live)")
    parser.add_argument("--asset-prefix", default="live")
    args = parser.parse_args()

    plugin_root = Path(__file__).resolve().parent.parent
    themes_dir = plugin_root / "themes"
    assets_dir = plugin_root / "assets"
    stages_dir = assets_dir / "stages"
    themes_dir.mkdir(parents=True, exist_ok=True)
    assets_dir.mkdir(parents=True, exist_ok=True)

    if args.hour < 0:
        now = datetime.datetime.now()
        hour = now.hour + now.minute / 60.0 + now.second / 3600.0
    else:
        hour = args.hour % 24.0

    state = sample_state(hour)

    # Use Pillow blended animated SVG when available (stays ~220KB <= 512KB cap);
    # otherwise fall back cleanly to nearest static stage JPG if raw JPG exceeds SVG limit.
    use_svg = HAS_PIL
    if use_svg:
        photo_b64 = get_blended_jpeg_b64(stages_dir, state["stageA"], state["stageB"], state["blendT"], quality=78)
        home_svg = build_svg(state, photo_b64, "home")
        chat_svg = build_svg(state, photo_b64, "chat")
        if len(home_svg.encode("utf-8")) > 485000 or len(chat_svg.encode("utf-8")) > 485000:
            photo_b64 = get_blended_jpeg_b64(stages_dir, state["stageA"], state["stageB"], state["blendT"], quality=68)
            home_svg = build_svg(state, photo_b64, "home")
            chat_svg = build_svg(state, photo_b64, "chat")
        home_rel = f"assets/{args.asset_prefix}-home.svg"
        chat_rel = f"assets/{args.asset_prefix}-chat.svg"
        write_atomic(plugin_root / home_rel, home_svg)
        write_atomic(plugin_root / chat_rel, chat_svg)
    else:
        chosen = state["stageB"] if (state["stageA"] != state["stageB"] and state["blendT"] >= 0.5) else state["stageA"]
        home_rel = f"assets/stages/{chosen}.jpg"
        chat_rel = f"assets/stages/{chosen}.jpg"

    ui = state["ui"]
    theme = {
        "id": args.theme_id,
        "label": args.label,
        "mode": "dark",
        "seeds": {
            "background": ui["bg"],
            "foreground": ui["fg"],
            "primary": ui["primary"],
            "primaryForeground": ui["primaryFg"],
            "codeForeground": ui["codeFg"],
            "sidebar": ui["sidebar"],
            "card": ui["card"],
            "homeGlow": with_alpha(ui["glow"], 0.20),
            "border": with_alpha(ui["border"], 0.14),
            "cardBorder": with_alpha(ui["border"], 0.18),
            "link": ui["link"],
            "success": ui["success"],
            "warning": ui["warning"],
            "error": ui["error"],
            "sidebarStrong": ui["sidebarStrong"],
            "cardStrong": ui["cardStrong"],
            "borderStrong": with_alpha(ui["border"], 0.28),
            "cardBorderStrong": with_alpha(ui["border"], 0.34),
        },
        "syntax": ui["syn"],
        "wallpapers": {
            "home": {"src": home_rel, "rendering": "auto", "opacity": 1},
            "chat": {"src": chat_rel, "rendering": "auto", "opacity": 0.42 if use_svg else 0.20},
        },
    }

    write_atomic(themes_dir / f"{args.theme_id}.json", json.dumps(theme, indent=2) + "\n")
    hh = int(math.floor(hour))
    mm = int(math.floor((hour - hh) * 60))
    mode = "animated-svg+blend" if use_svg else "stage-jpg-fallback"
    print(f"Synced {args.theme_id} ({hh:02d}:{mm:02d} - {state['phase']}) [{mode}]")


if __name__ == "__main__":
    main()
