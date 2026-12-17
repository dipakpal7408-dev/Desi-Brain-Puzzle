"""
Deterministic generator & mathematical forward-solver for all 200 levels
of Desi Brain Puzzle 3D (Worlds 1-5 Standard + Worlds 6-10 Master Nightmare).

Produces:
  scripts/levels/level_data.gd
"""

from __future__ import annotations

import os
import random
from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]

WORLDS = [
    {"id": 1, "name": "Jaipur Courtyard", "subtitle": "Terracotta & Brass", "music": "heritage"},
    {"id": 2, "name": "Varanasi Twilight", "subtitle": "Indigo & Diya Gold", "music": "twilight"},
    {"id": 3, "name": "Kerala Backwaters", "subtitle": "Emerald & Monsoon", "music": "heritage"},
    {"id": 4, "name": "Himalayan Zenith", "subtitle": "Glacier & Aurora", "music": "twilight"},
    {"id": 5, "name": "Cyber Rangoli", "subtitle": "Obsidian & Neon", "music": "cyber"},
    {"id": 6, "name": "Konark Sun Vault", "subtitle": "Master • Solar Bronze", "music": "grandmaster"},
    {"id": 7, "name": "Ajanta Obsidian", "subtitle": "Master • Basalt Crimson", "music": "twilight"},
    {"id": 8, "name": "Thar Mirage", "subtitle": "Master • Sapphire Gold", "music": "heritage"},
    {"id": 9, "name": "Kailash Storm", "subtitle": "Expert • Storm Lightning", "music": "grandmaster"},
    {"id": 10, "name": "Aryabhata Singularity", "subtitle": "Grandmaster • Quantum Core", "music": "cyber"},
]


@dataclass
class ArrowSpec:
    x: int
    y: int
    dx: int
    dy: int
    kind: str = "normal"  # normal | key | locked | frozen
    ice: int = 0
    color_idx: int = 0


def ray_cells(x: int, y: int, dx: int, dy: int, size: int) -> List[Tuple[int, int]]:
    cells: List[Tuple[int, int]] = []
    cx, cy = x + dx, y + dy
    while 0 <= cx < size and 0 <= cy < size:
        cells.append((cx, cy))
        cx += dx
        cy += dy
    return cells


def forward_solve_greedy_and_stats(
    size: int,
    pillars: List[Tuple[int, int]],
    arrows: List[ArrowSpec],
) -> Tuple[bool, List[int], int]:
    """
    Independently verifies that the level is 100% solvable from the starting state,
    and counts how many arrows are immediately movable at step 0 (initial_open).
    """
    pillar_set = set(pillars)
    remaining = {i: a for i, a in enumerate(arrows)}
    escaped_count = 0
    order: List[int] = []
    initial_open = -1

    while remaining:
        occupied = {(a.x, a.y) for a in remaining.values()} | pillar_set
        keys_left = any(a.kind == "key" for a in remaining.values())

        movable: List[int] = []
        for idx, a in remaining.items():
            if a.kind == "locked" and keys_left:
                continue
            if a.kind == "frozen" and escaped_count < a.ice:
                continue
            blocked = False
            for rc in ray_cells(a.x, a.y, a.dx, a.dy, size):
                if rc in occupied:
                    blocked = True
                    break
            if not blocked:
                movable.append(idx)

        if initial_open == -1:
            initial_open = len(movable)

        if not movable:
            return False, order, initial_open

        def priority(idx: int) -> Tuple[int, int]:
            a = remaining[idx]
            is_key = 0 if a.kind == "key" else 1
            return (is_key, idx)

        movable.sort(key=priority)
        chosen = movable[0]
        del remaining[chosen]
        escaped_count += 1
        order.append(chosen)

    return True, order, initial_open


def level_config(level_num: int) -> dict:
    world_idx = (level_num - 1) // 20  # 0..9
    local_lvl = ((level_num - 1) % 20) + 1  # 1..20
    is_boss = (level_num % 10 == 0)

    if level_num == 1:
        size = 4
        target_arrows = 5
        pillar_count = 0
        use_keys = False
        use_ice = False
        num_keys = 0
        max_ice = 0
    elif level_num <= 5:
        size = 4
        target_arrows = 5 + level_num  # 7..10
        pillar_count = 0
        use_keys = False
        use_ice = False
        num_keys = 0
        max_ice = 0
    elif level_num <= 12:
        size = 5
        target_arrows = 10 + (level_num - 5) // 2
        pillar_count = 1 if level_num >= 8 else 0
        use_keys = False
        use_ice = False
        num_keys = 0
        max_ice = 0
    elif level_num <= 20:
        size = 5 if level_num < 17 else 6
        target_arrows = 13 + (level_num - 12) // 2 + (2 if is_boss else 0)
        pillar_count = 2 if level_num < 18 else 3
        use_keys = False
        use_ice = False
        num_keys = 0
        max_ice = 0
    elif level_num <= 40:
        size = 5 if level_num <= 24 else 6
        target_arrows = 14 + (local_lvl // 4) + (2 if is_boss else 0)
        pillar_count = 2 + (1 if local_lvl >= 10 else 0)
        use_keys = True
        use_ice = False
        num_keys = 1
        max_ice = 0
    elif level_num <= 60:
        size = 6
        target_arrows = 16 + (local_lvl // 3) + (2 if is_boss else 0)
        pillar_count = 2 + (1 if local_lvl >= 8 else 0)
        use_keys = (local_lvl >= 5)
        use_ice = True
        num_keys = 1
        max_ice = 4
    elif level_num <= 80:
        size = 6 if level_num <= 68 else 7
        target_arrows = 19 + (local_lvl // 3) + (3 if is_boss else 0)
        pillar_count = 3 + (1 if size == 7 else 0)
        use_keys = True
        use_ice = True
        num_keys = 1
        max_ice = 4
    elif level_num <= 100:
        size = 7
        target_arrows = 22 + (local_lvl // 3) + (4 if is_boss else 0)
        pillar_count = 4 + (1 if local_lvl >= 12 else 0)
        use_keys = True
        use_ice = True
        num_keys = 2
        max_ice = 4
    elif level_num <= 120:
        # World 6: Konark Sun Vault (7x7 -> 8x8)
        size = 7 if level_num <= 108 else 8
        target_arrows = 28 + (local_lvl // 3) + (3 if is_boss else 0)
        pillar_count = 5 + (1 if size == 8 else 0)
        use_keys = True
        use_ice = True
        num_keys = 2
        max_ice = 5
    elif level_num <= 140:
        # World 7: Ajanta Obsidian (8x8)
        size = 8
        target_arrows = 33 + (local_lvl // 3) + (4 if is_boss else 0)
        pillar_count = 6
        use_keys = True
        use_ice = True
        num_keys = 2
        max_ice = 5
    elif level_num <= 160:
        # World 8: Thar Mirage (8x8 -> 9x9)
        size = 8 if level_num <= 150 else 9
        target_arrows = 36 + (local_lvl // 3) + (4 if is_boss else 0)
        pillar_count = 6 + (1 if size == 9 else 0)
        use_keys = True
        use_ice = True
        num_keys = 2 + (1 if size == 9 else 0)
        max_ice = 6
    elif level_num <= 180:
        # World 9: Kailash Storm (9x9)
        size = 9
        target_arrows = 41 + (local_lvl // 3) + (4 if is_boss else 0)
        pillar_count = 7 + (1 if local_lvl >= 10 else 0)
        use_keys = True
        use_ice = True
        num_keys = 3
        max_ice = 6
    else:
        # World 10: Aryabhata Singularity (9x9 Extreme Nightmare)
        size = 9
        target_arrows = 45 + (local_lvl // 3) + (5 if is_boss else 0)
        pillar_count = 8 + (1 if local_lvl >= 12 else 0)
        use_keys = True
        use_ice = True
        num_keys = 3
        max_ice = 7

    max_cells = size * size - pillar_count - 2
    target_arrows = min(target_arrows, max_cells)

    return {
        "level": level_num,
        "world": world_idx + 1,
        "size": size,
        "target_arrows": target_arrows,
        "pillar_count": pillar_count,
        "use_keys": use_keys,
        "use_ice": use_ice,
        "num_keys": num_keys,
        "max_ice": max_ice,
        "is_boss": is_boss,
    }


def generate_handcrafted_level_1() -> dict:
    arrows = [
        ArrowSpec(3, 1, 1, 0, "normal", 0, 0),
        ArrowSpec(1, 1, 1, 0, "normal", 0, 1),
        ArrowSpec(1, 3, 0, -1, "normal", 0, 2),
        ArrowSpec(0, 3, 1, 0, "normal", 0, 3),
        ArrowSpec(0, 0, 0, 1, "normal", 0, 4),
    ]
    return {
        "level": 1,
        "world": 1,
        "size": 4,
        "pillars": [],
        "arrows": arrows,
        "is_boss": False,
        "title": "First Escape",
        "hint_text": "Tap an arrow with a clear path to the edge!",
    }


def generate_puzzle(cfg: dict, seed_offset: int = 0) -> Optional[dict]:
    if cfg["level"] == 1:
        return generate_handcrafted_level_1()

    rng = random.Random(cfg["level"] * 7919 + seed_offset * 104729 + 2026)
    size = cfg["size"]
    pillar_count = cfg["pillar_count"]
    target_arrows = cfg["target_arrows"]

    inner_candidates = [
        (x, y)
        for x in range(1, size - 1)
        for y in range(1, size - 1)
    ]
    all_candidates = [
        (x, y)
        for x in range(size)
        for y in range(size)
    ]
    rng.shuffle(inner_candidates)
    rng.shuffle(all_candidates)
    pillars: List[Tuple[int, int]] = []
    for pt in inner_candidates + all_candidates:
        if len(pillars) >= pillar_count:
            break
        if pt not in pillars:
            pillars.append(pt)
    pillar_set = set(pillars)

    placed_reverse: List[ArrowSpec] = []
    occupied_cells = set(pillar_set)

    attempts = 0
    max_attempts = 700 if cfg["level"] > 100 else 450
    while len(placed_reverse) < target_arrows and attempts < max_attempts:
        attempts += 1
        candidates: List[Tuple[int, int, int, int, int]] = []

        blocking_bonus: Dict[Tuple[int, int], int] = {}
        for prev in placed_reverse:
            for rc in ray_cells(prev.x, prev.y, prev.dx, prev.dy, size):
                blocking_bonus[rc] = blocking_bonus.get(rc, 0) + 1

        for x in range(size):
            for y in range(size):
                if (x, y) in occupied_cells:
                    continue
                for dx, dy in DIRS:
                    rcells = ray_cells(x, y, dx, dy, size)
                    if any(rc in occupied_cells for rc in rcells):
                        continue
                    blocks = blocking_bonus.get((x, y), 0)
                    if cfg["level"] > 100:
                        # Strongly prefer cells that block existing rays AND have long inward rays
                        # so subsequent arrows can block them too!
                        score = blocks * 28 + len(rcells) * 6
                        if blocks == 0 and len(placed_reverse) > 2:
                            score -= 35
                        if len(rcells) == 0:
                            score -= 40
                    else:
                        score = blocks * 10 + len(rcells)
                        if len(rcells) == 0:
                            score -= 4
                    candidates.append((score, x, y, dx, dy))

        if not candidates:
            break

        candidates.sort(key=lambda item: item[0], reverse=True)
        # Tighter candidate selection on >100 difficulty creates trickier webs!
        divisor = 6 if cfg["level"] > 100 else 4
        top_k = min(len(candidates), max(2, len(candidates) // divisor))
        _, x, y, dx, dy = candidates[rng.randrange(top_k)]

        color_idx = len(placed_reverse) % 6
        placed_reverse.append(ArrowSpec(x, y, dx, dy, "normal", 0, color_idx))
        occupied_cells.add((x, y))

    if len(placed_reverse) < max(5, target_arrows - 3):
        return None

    forward = list(reversed(placed_reverse))
    n = len(forward)

    if cfg["use_keys"] and n >= 8:
        num_keys = min(cfg["num_keys"], max(1, n // 6))
        start_k = max(2 if cfg["level"] > 100 else 1, n // 4)
        end_k = max(start_k + num_keys, (n * 3) // 5 if cfg["level"] > 100 else n // 2)
        key_pool = list(range(start_k, min(n - 2, end_k)))
        if len(key_pool) >= num_keys:
            key_positions = sorted(rng.sample(key_pool, num_keys))
            last_key_pos = max(key_positions)
            for kp in key_positions:
                forward[kp].kind = "key"

            lock_candidates = list(range(last_key_pos + 1, n))
            if lock_candidates:
                base_locks = 3 + (cfg["world"] - 5) // 2 if cfg["level"] > 100 else 2
                if cfg["is_boss"]:
                    base_locks += 1
                lock_count = min(len(lock_candidates), base_locks)
                for lp in rng.sample(lock_candidates, lock_count):
                    forward[lp].kind = "locked"

    if cfg["use_ice"] and n >= 10:
        min_pos = 3 if cfg["level"] > 100 else 2
        frozen_candidates = [i for i in range(min_pos, n) if forward[i].kind == "normal"]
        if frozen_candidates:
            freeze_count = min(
                len(frozen_candidates),
                (3 + (cfg["world"] - 5)) if cfg["level"] > 100 else (2 + (1 if cfg["world"] >= 4 else 0)),
            )
            for fp in rng.sample(frozen_candidates, freeze_count):
                max_possible_ice = min(cfg["max_ice"], fp)
                min_possible_ice = min(max_possible_ice, 2 if cfg["level"] <= 100 else 3)
                ice_val = rng.randint(max(1, min_possible_ice), max_possible_ice)
                forward[fp].kind = "frozen"
                forward[fp].ice = ice_val

    display_arrows = list(forward)
    rng.shuffle(display_arrows)

    ok, _, initial_open = forward_solve_greedy_and_stats(size, pillars, display_arrows)
    if not ok:
        return None

    # Enforce strict bottlenecking on difficult Master levels (101-200)
    if cfg["level"] > 100:
        max_open = max(2, n // 8)
        if initial_open > max_open and seed_offset < 45:
            return None
    elif cfg["level"] > 10 and initial_open > max(4, n // 2) and seed_offset < 12:
        return None

    title = generate_level_title(cfg["level"], cfg["world"], cfg["is_boss"])
    hint_text = get_level_hint(cfg)

    return {
        "level": cfg["level"],
        "world": cfg["world"],
        "size": size,
        "pillars": pillars,
        "arrows": display_arrows,
        "is_boss": cfg["is_boss"],
        "title": title,
        "hint_text": hint_text,
        "initial_open": initial_open,
    }


def generate_level_title(level_num: int, world: int, is_boss: bool) -> str:
    if is_boss:
        boss_names = {
            10: "Hawa Mahal Gate",
            20: "Amber Fort Boss",
            30: "Dashashwamedh Trial",
            40: "Ganga Aarti Boss",
            50: "Alleppey Labyrinth",
            60: "Monsoon Crown Boss",
            70: "Rohtang Pass Trial",
            80: "Everest Crest Boss",
            90: "Neon Mandala Core",
            100: "Chanakya Finale",
            110: "Sun Chariot Trial",
            120: "Konark Apex Boss",
            130: "Basalt Cavern Trial",
            140: "Ajanta Sanctum Boss",
            150: "Dune Vortex Trial",
            160: "Mirage Citadel Boss",
            170: "Thunder Ridge Trial",
            180: "Kailash Wrath Boss",
            190: "Zero Paradox Trial",
            200: "Brahma Singularity",
        }
        return boss_names.get(level_num, f"World {world} Boss")

    prefixes = [
        "Lotus", "Saffron", "Diya", "Chakra", "Peacock",
        "Banyan", "Temple", "Sandstone", "Monsoon", "Kite",
        "Raga", "Sitar", "Rangoli", "Palace", "Bazaar",
        "Zari", "Panna", "Neelam", "Indra", "Chola",
        "Vajra", "Surya", "Rudra", "Agni", "Nakshatra",
    ]
    suffixes = [
        "Step", "Gate", "Knot", "Maze", "Path",
        "Spiral", "Vault", "Lock", "Bridge", "Spark",
        "Orbit", "Weave", "Cross", "Flow", "Pulse",
        "Matrix", "Crux", "Cipher", "Eclipse", "Abyss",
    ]
    p = prefixes[(level_num * 3 + world) % len(prefixes)]
    s = suffixes[(level_num * 7 + world * 2) % len(suffixes)]
    return f"{p} {s}"


def get_level_hint(cfg: dict) -> str:
    lvl = cfg["level"]
    if lvl == 1:
        return "Tap an arrow with a clear path to the edge!"
    if lvl == 8:
        return "Carved Stone Pillars block any arrow aimed through them."
    if lvl == 21:
        return "Free the Golden Key arrow to unlock Sealed purple arrows!"
    if lvl == 41:
        return "Escape other arrows to crack the frost on Ice arrows!"
    if lvl == 101:
        return "Welcome to Master Mode (101-200)! Fewer open paths — inspect carefully."
    if cfg["is_boss"]:
        return "Boss Arena! Watch your hearts — precision earns 3 stars."
    if lvl > 100:
        return "Master Arena: Think 3 moves ahead — losing all hearts forces a Retry!"
    if cfg["use_keys"] and cfg["use_ice"]:
        return "Peel outer layers to thaw ice and reach the Golden Key."
    if cfg["use_keys"]:
        return "Locate the Golden Key arrow's escape route first."
    return "Clear outer arrows first to open paths for inner arrows."


def write_gdscript(levels: List[dict], out_path: str) -> None:
    lines: List[str] = []
    lines.append("# Auto-generated and solver-verified by tools/generate_levels.py")
    lines.append("# Contains 200 mathematically verified 3D Arrow Escape levels across 10 Worlds.")
    lines.append("extends RefCounted")
    lines.append("class_name LevelDatabase")
    lines.append("")
    lines.append("const TOTAL_LEVELS := 200")
    lines.append("")
    lines.append("const WORLDS := [")
    for w in WORLDS:
        lines.append(
            f'\t{{"id": {w["id"]}, "name": "{w["name"]}", "subtitle": "{w["subtitle"]}", "music": "{w["music"]}"}},'
        )
    lines.append("]")
    lines.append("")
    lines.append("# Compact level dictionary:")
    lines.append("#   l: level (1..200), w: world (1..10), s: board size (4..9), b: boss (bool),")
    lines.append("#   t: title, h: hint, p: pillars [[x,y],...],")
    lines.append('#   a: arrows [[x, y, dx, dy, kind_code, ice, color_idx], ...]')
    lines.append("#   kind_code: 0=normal, 1=key, 2=locked, 3=frozen")
    lines.append("const LEVELS := [")

    kind_map = {"normal": 0, "key": 1, "locked": 2, "frozen": 3}

    for lvl in levels:
        pillars_str = ",".join(f"[{px},{py}]" for px, py in lvl["pillars"])
        arrows_str = ",".join(
            f"[{a.x},{a.y},{a.dx},{a.dy},{kind_map[a.kind]},{a.ice},{a.color_idx}]"
            for a in lvl["arrows"]
        )
        boss_str = "true" if lvl["is_boss"] else "false"
        title_esc = lvl["title"].replace('"', '\\"')
        hint_esc = lvl["hint_text"].replace('"', '\\"')
        lines.append(
            f'\t{{"l":{lvl["level"]},"w":{lvl["world"]},"s":{lvl["size"]},"b":{boss_str},'
            f'"t":"{title_esc}","h":"{hint_esc}","p":[{pillars_str}],"a":[{arrows_str}]}},'
        )

    lines.append("]")
    lines.append("")
    lines.append("static func get_level(level_num: int) -> Dictionary:")
    lines.append("\tvar idx := clampi(level_num - 1, 0, LEVELS.size() - 1)")
    lines.append("\treturn LEVELS[idx]")
    lines.append("")
    lines.append("static func get_world(world_id: int) -> Dictionary:")
    lines.append("\tvar idx := clampi(world_id - 1, 0, WORLDS.size() - 1)")
    lines.append("\treturn WORLDS[idx]")
    lines.append("")
    lines.append("static func kind_from_code(code: int) -> String:")
    lines.append("\tmatch code:")
    lines.append('\t\t1: return "key"')
    lines.append('\t\t2: return "locked"')
    lines.append('\t\t3: return "frozen"')
    lines.append('\t\t_: return "normal"')
    lines.append("")

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(lines))


def main() -> None:
    generated: List[dict] = []
    for num in range(1, 201):
        cfg = level_config(num)
        lvl = None
        for attempt in range(60):
            lvl = generate_puzzle(cfg, seed_offset=attempt)
            if lvl is not None:
                break
        if lvl is None:
            raise RuntimeError(f"Failed to generate solvable level {num}")

        ok, order, initial_open = forward_solve_greedy_and_stats(
            lvl["size"], lvl["pillars"], lvl["arrows"]
        )
        if not ok or len(order) != len(lvl["arrows"]):
            raise RuntimeError(f"Verification failed on level {num}")

        all_coords = set(lvl["pillars"])
        for a in lvl["arrows"]:
            if (a.x, a.y) in all_coords:
                raise RuntimeError(f"Overlap detected at level {num}: {(a.x, a.y)}")
            all_coords.add((a.x, a.y))

        generated.append(lvl)

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_gd = os.path.join(repo_root, "scripts", "levels", "level_data.gd")
    write_gdscript(generated, out_gd)

    std = generated[:100]
    exp = generated[100:]
    print(f"Generated & verified {len(generated)} levels -> {out_gd}")
    print(
        f"Levels 1-100: arrows {min(len(l['arrows']) for l in std)}..{max(len(l['arrows']) for l in std)} | "
        f"Levels 101-200: arrows {min(len(l['arrows']) for l in exp)}..{max(len(l['arrows']) for l in exp)} | "
        f"Avg open moves (101-200): {sum(l['initial_open'] for l in exp)/len(exp):.2f}"
    )


if __name__ == "__main__":
    main()
