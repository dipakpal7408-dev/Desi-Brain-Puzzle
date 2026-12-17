"""
Generates high-resolution app icons, Android adaptive icons, and
the base Play Store 1024x500 feature graphic using antialiased 2x supersampled
numpy rendering + pure-Python zlib PNG output.
"""

from __future__ import annotations

import os
import struct
import zlib
import numpy as np


def save_png(path: str, rgba: np.ndarray) -> None:
    """Writes uint8 (H, W, 4) RGBA array as a valid PNG file."""
    os.makedirs(os.path.dirname(path), exist_ok=True)
    h, w, _ = rgba.shape
    raw_rows = b"".join(b"\x00" + rgba[y].tobytes() for y in range(h))
    compressed = zlib.compress(raw_rows, level=9)

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack("!I", len(data)) + tag + data + struct.pack("!I", crc)

    ihdr = struct.pack("!IIBBBBB", w, h, 8, 6, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", compressed) + chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)


def alpha_blend(dst: np.ndarray, src: np.ndarray) -> np.ndarray:
    """Blends float32 premultiplied-alpha or straight RGBA src over dst."""
    sa = src[..., 3:4]
    da = dst[..., 3:4]
    out_a = sa + da * (1.0 - sa)
    safe_a = np.maximum(out_a, 1e-6)
    out_rgb = (src[..., :3] * sa + dst[..., :3] * da * (1.0 - sa)) / safe_a
    return np.concatenate([out_rgb, out_a], axis=-1)


def sd_rounded_box(px: np.ndarray, py: np.ndarray, hw: float, hh: float, r: float) -> np.ndarray:
    qx = np.abs(px) - hw + r
    qy = np.abs(py) - hh + r
    outside = np.sqrt(np.maximum(qx, 0.0) ** 2 + np.maximum(qy, 0.0) ** 2)
    inside = np.minimum(np.maximum(qx, qy), 0.0)
    return outside + inside - r


def sd_triangle(px: np.ndarray, py: np.ndarray, p0, p1, p2) -> np.ndarray:
    """Exact signed distance to triangle (p0, p1, p2)."""
    pts = [(p0, p1), (p1, p2), (p2, p0)]
    dists = []
    signs = []
    for (ax, ay), (bx, by) in pts:
        ex, ey = bx - ax, by - ay
        wx, wy = px - ax, py - ay
        denom = ex * ex + ey * ey
        t = np.clip((wx * ex + wy * ey) / denom, 0.0, 1.0)
        dx = wx - ex * t
        dy = wy - ey * t
        dists.append(dx * dx + dy * dy)
        signs.append(ex * wy - ey * wx)
    min_d = np.sqrt(np.minimum(np.minimum(dists[0], dists[1]), dists[2]))
    # Inside check (all signs same side)
    all_pos = (signs[0] >= 0) & (signs[1] >= 0) & (signs[2] >= 0)
    all_neg = (signs[0] <= 0) & (signs[1] <= 0) & (signs[2] <= 0)
    inside = all_pos | all_neg
    return np.where(inside, -min_d, min_d)


def draw_arrow_3d(
    canvas: np.ndarray,
    cx: float,
    cy: float,
    angle_deg: float,
    scale: float,
    top_rgb: tuple,
    side_rgb: tuple,
    glow_rgb: tuple,
) -> np.ndarray:
    h, w, _ = canvas.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)

    rad = np.deg2rad(angle_deg)
    ca, sa = np.cos(-rad), np.sin(-rad)

    def arrow_sdf(ox: float, oy: float) -> np.ndarray:
        dx = (xx - (cx + ox)) / scale
        dy = (yy - (cy + oy)) / scale
        lx = dx * ca - dy * sa
        ly = dx * sa + dy * ca
        shaft = sd_rounded_box(lx + 0.14, ly, 0.28, 0.115, 0.05)
        head = sd_triangle(lx, ly, (0.46, 0.0), (0.04, -0.30), (0.04, 0.30))
        return np.minimum(shaft, head)

    # Drop shadow
    d_shadow = arrow_sdf(0.0, scale * 0.14)
    shadow_alpha = np.clip(1.0 - (d_shadow + 0.05) / 0.22, 0.0, 1.0) * 0.45
    shadow_layer = np.zeros_like(canvas)
    shadow_layer[..., 3] = shadow_alpha
    canvas = alpha_blend(canvas, shadow_layer)

    # Extruded 3D bottom bevel
    d_extrude = arrow_sdf(0.0, scale * 0.075)
    ext_mask = np.clip(0.5 - d_extrude * (scale * 0.45), 0.0, 1.0)
    ext_layer = np.zeros_like(canvas)
    ext_layer[..., :3] = np.array(side_rgb, dtype=np.float32) / 255.0
    ext_layer[..., 3] = ext_mask
    canvas = alpha_blend(canvas, ext_layer)

    # Top glossy face with diagonal highlight gradient
    d_top = arrow_sdf(0.0, 0.0)
    top_mask = np.clip(0.5 - d_top * (scale * 0.45), 0.0, 1.0)
    grad = np.clip(0.5 + 0.5 * ((xx - cx) * (-0.5) + (yy - cy) * (-0.8)) / (scale * 0.6), 0.0, 1.0)
    top_col = np.array(top_rgb, dtype=np.float32) / 255.0
    glow_col = np.array(glow_rgb, dtype=np.float32) / 255.0
    face_rgb = top_col[None, None, :] * (1.0 - 0.35 * grad[..., None]) + glow_col[None, None, :] * (0.35 * grad[..., None])

    # Crisp inner specular edge
    inner_rim = np.clip(1.0 - np.abs(d_top + 0.025) / 0.03, 0.0, 1.0) * top_mask * 0.35
    face_rgb = np.clip(face_rgb + inner_rim[..., None], 0.0, 1.0)

    top_layer = np.concatenate([face_rgb, top_mask[..., None]], axis=-1)
    canvas = alpha_blend(canvas, top_layer)
    return canvas


def render_backdrop(w: int, h: int, rounded_mask: bool = False) -> np.ndarray:
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    nx = (xx / w) - 0.5
    ny = (yy / h) - 0.5

    # Deep royal indigo -> twilight slate gradient
    bg_top = np.array([14, 24, 54], dtype=np.float32) / 255.0
    bg_bot = np.array([28, 17, 56], dtype=np.float32) / 255.0
    t_y = np.clip((yy / h), 0.0, 1.0)[..., None]
    rgb = bg_top * (1.0 - t_y) + bg_bot * t_y

    # Warm saffron glow top-left + cyan glow bottom-right
    r1 = np.exp(-((nx + 0.25) ** 2 + (ny + 0.22) ** 2) * 5.2)[..., None]
    r2 = np.exp(-((nx - 0.28) ** 2 + (ny - 0.26) ** 2) * 5.5)[..., None]
    rgb += r1 * (np.array([255, 165, 55], dtype=np.float32) / 255.0) * 0.34
    rgb += r2 * (np.array([45, 212, 255], dtype=np.float32) / 255.0) * 0.28

    # Subtle Desi Mandala concentric rings (aspect-ratio corrected!)
    aspect = float(w) / float(h)
    mx = nx * aspect - (0.27 * aspect if w > h * 1.4 else 0.0)
    rad = np.sqrt(mx * mx + ny * ny)
    ang = np.arctan2(ny, mx)
    ring1 = np.exp(-((rad - 0.36) ** 2) / 0.00018) * 0.16
    ring2 = np.exp(-((rad - 0.43) ** 2) / 0.00012) * 0.12
    petals = np.exp(-((rad - (0.395 + 0.02 * np.cos(12.0 * ang))) ** 2) / 0.00009) * 0.14
    gold = np.array([255, 206, 107], dtype=np.float32) / 255.0
    rgb = np.clip(rgb + (ring1 + ring2 + petals)[..., None] * gold, 0.0, 1.0)

    alpha = np.ones((h, w, 1), dtype=np.float32)
    if rounded_mask:
        d = sd_rounded_box(xx - w * 0.5, yy - h * 0.5, w * 0.47, h * 0.47, w * 0.21)
        alpha[..., 0] = np.clip(0.5 - d * 0.9, 0.0, 1.0)

    return np.concatenate([rgb, alpha], axis=-1)


def draw_board_plinth(canvas: np.ndarray, cx: float, cy: float, size: float) -> np.ndarray:
    h, w, _ = canvas.shape
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # 3D-feel tilted board card
    d_shadow = sd_rounded_box(xx - cx, yy - (cy + size * 0.06), size * 0.52, size * 0.52, size * 0.13)
    sh_a = np.clip(1.0 - (d_shadow + size * 0.02) / (size * 0.12), 0.0, 1.0) * 0.55
    sh = np.zeros_like(canvas)
    sh[..., 3] = sh_a
    canvas = alpha_blend(canvas, sh)

    d_base = sd_rounded_box(xx - cx, yy - (cy + size * 0.03), size * 0.52, size * 0.52, size * 0.13)
    m_base = np.clip(0.5 - d_base, 0.0, 1.0)
    base_l = np.zeros_like(canvas)
    base_l[..., :3] = np.array([25, 41, 78], dtype=np.float32) / 255.0
    base_l[..., 3] = m_base
    canvas = alpha_blend(canvas, base_l)

    d_top = sd_rounded_box(xx - cx, yy - cy, size * 0.52, size * 0.52, size * 0.13)
    m_top = np.clip(0.5 - d_top, 0.0, 1.0)
    rim = np.clip(1.0 - np.abs(d_top + 2.0) / 3.5, 0.0, 1.0) * m_top
    top_l = np.zeros_like(canvas)
    top_l[..., :3] = (np.array([38, 62, 108], dtype=np.float32) / 255.0) + rim[..., None] * 0.28
    top_l[..., 3] = m_top
    canvas = alpha_blend(canvas, top_l)

    # 2x2 subtle recessed tile grid inside plinth
    step = size * 0.44
    for gx in (-0.5, 0.5):
        for gy in (-0.5, 0.5):
            tx = cx + gx * step
            ty = cy + gy * step
            dt = sd_rounded_box(xx - tx, yy - ty, size * 0.19, size * 0.19, size * 0.05)
            mt = np.clip(0.5 - dt, 0.0, 1.0)
            tl = np.zeros_like(canvas)
            tl[..., :3] = np.array([28, 47, 86], dtype=np.float32) / 255.0
            tl[..., 3] = mt * 0.85
            canvas = alpha_blend(canvas, tl)

    return canvas


def build_app_icon(out_512: str, out_192: str, out_fg: str, out_bg: str) -> None:
    # Render at 1024x1024 then downsample 2x2 -> 512x512 for razor-sharp antialiasing
    S = 1024
    bg = render_backdrop(S, S, rounded_mask=False)

    fg = np.zeros((S, S, 4), dtype=np.float32)
    fg = draw_board_plinth(fg, S * 0.5, S * 0.51, S * 0.62)

    # 4 crisp interlocking 3D arrows in Desi jewel colors (Cyan, Saffron Gold, Magenta Pink, Emerald)
    fg = draw_arrow_3d(fg, S * 0.37, S * 0.37, 0.0, S * 0.25, (66, 214, 255), (20, 118, 175), (195, 245, 255))
    fg = draw_arrow_3d(fg, S * 0.64, S * 0.38, 90.0, S * 0.25, (255, 196, 61), (188, 102, 12), (255, 242, 175))
    fg = draw_arrow_3d(fg, S * 0.36, S * 0.64, -90.0, S * 0.25, (124, 232, 102), (42, 138, 48), (210, 255, 195))
    fg = draw_arrow_3d(fg, S * 0.63, S * 0.64, 180.0, S * 0.25, (255, 102, 140), (168, 34, 76), (255, 198, 216))

    # Downsample 2x2 for 512x512 Play Store Hi-Res icon
    full = alpha_blend(bg, fg)
    full_512 = full.reshape(512, 2, 512, 2, 4).mean(axis=(1, 3))
    save_png(out_512, (np.clip(full_512, 0, 1) * 255).astype(np.uint8))

    # Render exact 432x432 Android Adaptive Icon layers (864x864 -> 2x2 downsample)
    A = 864
    bg_a = render_backdrop(A, A, rounded_mask=False)
    bg_432 = bg_a.reshape(432, 2, 432, 2, 4).mean(axis=(1, 3))
    save_png(out_bg, (np.clip(bg_432, 0, 1) * 255).astype(np.uint8))

    fg_a = np.zeros((A, A, 4), dtype=np.float32)
    fg_a = draw_board_plinth(fg_a, A * 0.5, A * 0.51, A * 0.52)
    fg_a = draw_arrow_3d(fg_a, A * 0.39, A * 0.39, 0.0, A * 0.21, (66, 214, 255), (20, 118, 175), (195, 245, 255))
    fg_a = draw_arrow_3d(fg_a, A * 0.62, A * 0.40, 90.0, A * 0.21, (255, 196, 61), (188, 102, 12), (255, 242, 175))
    fg_a = draw_arrow_3d(fg_a, A * 0.38, A * 0.62, -90.0, A * 0.21, (124, 232, 102), (42, 138, 48), (210, 255, 195))
    fg_a = draw_arrow_3d(fg_a, A * 0.61, A * 0.62, 180.0, A * 0.21, (255, 102, 140), (168, 34, 76), (255, 198, 216))
    fg_432 = fg_a.reshape(432, 2, 432, 2, 4).mean(axis=(1, 3))
    save_png(out_fg, (np.clip(fg_432, 0, 1) * 255).astype(np.uint8))

    # 192x192 rounded launcher icon
    rounded = render_backdrop(768, 768, rounded_mask=True)
    fg_r = np.zeros((768, 768, 4), dtype=np.float32)
    fg_r = draw_board_plinth(fg_r, 768 * 0.5, 768 * 0.51, 768 * 0.64)
    fg_r = draw_arrow_3d(fg_r, 768 * 0.37, 768 * 0.37, 0.0, 768 * 0.26, (66, 214, 255), (20, 118, 175), (195, 245, 255))
    fg_r = draw_arrow_3d(fg_r, 768 * 0.64, 768 * 0.38, 90.0, 768 * 0.26, (255, 196, 61), (188, 102, 12), (255, 242, 175))
    fg_r = draw_arrow_3d(fg_r, 768 * 0.36, 768 * 0.64, -90.0, 768 * 0.26, (124, 232, 102), (42, 138, 48), (210, 255, 195))
    fg_r = draw_arrow_3d(fg_r, 768 * 0.63, 768 * 0.64, 180.0, 768 * 0.26, (255, 102, 140), (168, 34, 76), (255, 198, 216))
    comb_r = alpha_blend(rounded, fg_r)
    icon_192 = comb_r.reshape(192, 4, 192, 4, 4).mean(axis=(1, 3))
    save_png(out_192, (np.clip(icon_192, 0, 1) * 255).astype(np.uint8))


def build_feature_graphic_base(out_path: str) -> None:
    """Renders 1024x500 feature graphic background + 3D board art on the right."""
    W, H = 1024, 500
    canvas = render_backdrop(W, H, rounded_mask=False)
    canvas = draw_board_plinth(canvas, W * 0.77, H * 0.51, 320.0)
    canvas = draw_arrow_3d(canvas, W * 0.70, H * 0.38, 0.0, 125.0, (66, 214, 255), (20, 118, 175), (195, 245, 255))
    canvas = draw_arrow_3d(canvas, W * 0.84, H * 0.39, 90.0, 125.0, (255, 196, 61), (188, 102, 12), (255, 242, 175))
    canvas = draw_arrow_3d(canvas, W * 0.70, H * 0.64, -90.0, 125.0, (124, 232, 102), (42, 138, 48), (210, 255, 195))
    canvas = draw_arrow_3d(canvas, W * 0.84, H * 0.64, 180.0, 125.0, (255, 102, 140), (168, 34, 76), (255, 198, 216))
    save_png(out_path, (np.clip(canvas, 0, 1) * 255).astype(np.uint8))


def main() -> None:
    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    icons_dir = os.path.join(repo_root, "assets", "icons")
    store_dir = os.path.join(repo_root, "docs", "playstore", "assets")

    build_app_icon(
        os.path.join(icons_dir, "app_icon_512.png"),
        os.path.join(icons_dir, "icon_192.png"),
        os.path.join(icons_dir, "adaptive_foreground.png"),
        os.path.join(icons_dir, "adaptive_background.png"),
    )
    build_feature_graphic_base(os.path.join(store_dir, "feature_graphic_1024x500.png"))
    print("Generated icons & base feature graphic.")


if __name__ == "__main__":
    main()
