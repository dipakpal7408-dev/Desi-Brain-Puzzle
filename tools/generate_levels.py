"""
Deterministic generator & mathematical forward-solver for all 100 levels
of Desi Brain Puzzle 3D.

Produces:
  scripts/levels/level_data.gd
"""

from __future__ import annotations

import os
import random
from collections import deque
from dataclasses import dataclass
from typing import Dict, List, Optional, Tuple

DIRS = [(1, 0), (-1, 0), (0, 1), (0, -1)]

WORLDS = [
    {
        "id": 1,
        "name": "Jaipur Courtyard",
        "subtitle": "Terracotta & Brass",
        "music": "heritage",
    },
    {
        "id": 2,
        "name": "Varanasi Twilight",
        "subtitle": "Indigo & Diya Gold",
        "music": "twilight",
    },
    {
        "id": 3,
        "name": "Kerala Backwaters",
        "subtitle": "Emerald & Monsoon",
        "music": "heritage",
    },
    {
        "id": 4,
        "name": "Himalayan Zenith",
        "subtitle": "Glacier & Aurora",
        "music": "twilight",
    },
    {
        "id": 5,
        "name": "Cyber Rangoli",
        "subtitle": "Obsidian & Neon",
        "music": "cyber",
    },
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
        occupied = { (a.x, a.y) for a in remaining.values() } | pillar_set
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

        # Prefer escaping keys early, then arrows that unblock others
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
    world_idx = (level_num - 1) // 20  # 0..4
    local_lvl = ((level_num - 1) % 20) + 1  # 1..20
    is_boss = (level_num % 10 == 0)

    if level_num == 1:
        size = 4
        target_arrows = 5
        pillar_count = 0
        use_keys = False
        use_ice = False
    elif level_num <= 5:
        size = 4
        target_arrows = 5 + level_num  # 7..10
        pillar_count = 0
        use_keys = False
        use_ice = False
    elif level_num <= 12:
        size = 5
        target_arrows = 10 + (level_num - 5) // 2  # 10..13
        pillar_count = 1 if level_num >= 8 else 0
        use_keys = False
        use_ice = False
    elif level_num <= 20:
        size = 5 if level_num < 17 else 6
        target_arrows = 13 + (level_num - 12) // 2 + (2 if is_boss else 0)
        pillar_count = 2 if level_num < 18 else 3
        use_keys = False
        use_ice = False
    elif level_num <= 40:
        size = 5 if level_num <= 24 else 6
        target_arrows = 14 + (local_lvl // 4) + (2 if is_boss else 0)
        pillar_count = 2 + (1 if local_lvl >= 10 else 0)
        use_keys = True
        use_ice = False
    elif level_num <= 60:
        size = 6
        target_arrows = 16 + (local_lvl // 3) + (2 if is_boss else 0)
        pillar_count = 2 + (1 if local_lvl >= 8 else 0)
        use_keys = (local_lvl >= 5)
        use_ice = True
    elif level_num <= 80:
        size = 6 if level_num <= 68 else 7
        target_arrows = 19 + (local_lvl // 3) + (3 if is_boss else 0)
        pillar_count = 3 + (1 if size == 7 else 0)
        use_keys = True
        use_ice = True
    else:
        size = 7
        target_arrows = 22 + (local_lvl // 3) + (4 if is_boss else 0)
        pillar_count = 4 + (1 if local_lvl >= 12 else 0)
        use_keys = True
        use_ice = True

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
        "is_boss": is_boss,
    }


def generate_handcrafted_level_1() -> dict:
    # Gentle, crystal-clear Level 1 onboarding: 4x4, 5 arrows, obvious chain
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

    # Place pillars avoiding corners/edges too densely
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

    # Reverse construction:
    # placed_reverse[0] escapes LAST; placed_reverse[-1] escapes FIRST.
    placed_reverse: List[ArrowSpec] = []
    occupied_cells = set(pillar_set)

    attempts = 0
    while len(placed_reverse) < target_arrows and attempts < 400:
        attempts += 1
        # Collect all valid (x, y, dx, dy) whose forward ray is clear of occupied_cells
        candidates: List[Tuple[int, int, int, int, int]] = []

        # Cells that already block at least one placed arrow's ray get high score!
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
                    score = blocking_bonus.get((x, y), 0) * 10
                    # Slightly prefer longer rays so the board feels interlocking
                    score += len(rcells)
                    # Mild penalty for already sitting right on the edge facing outward
                    if len(rcells) == 0:
                        score -= 4
                    candidates.append((score, x, y, dx, dy))

        if not candidates:
            break

        # Sort by score descending and pick among top few with randomness
        candidates.sort(key=lambda item: item[0], reverse=True)
        top_k = min(len(candidates), max(2, len(candidates) // 4))
        _, x, y, dx, dy = candidates[rng.randrange(top_k)]

        color_idx = len(placed_reverse) % 6
        placed_reverse.append(ArrowSpec(x, y, dx, dy, "normal", 0, color_idx))
        occupied_cells.add((x, y))

    if len(placed_reverse) < max(5, target_arrows - 2):
        return None

    # Reverse into forward escape order: forward[0] escapes FIRST, forward[-1] escapes LAST
    forward = list(reversed(placed_reverse))
    n = len(forward)

    # Assign special mechanics cleanly preserving mathematical solvability
    if cfg["use_keys"] and n >= 8:
        # Place 1 key arrow (or 2 on boss / world 5 levels) in the first half of escape order
        num_keys = 2 if (cfg["world"] == 5 and n >= 18) else 1
        key_positions = sorted(rng.sample(range(max(1, n // 5), max(2, n // 2)), num_keys))
        last_key_pos = max(key_positions)
        for kp in key_positions:
            forward[kp].kind = "key"

        # Lock 2..4 arrows that strictly follow ALL keys in escape order
        lock_candidates = list(range(last_key_pos + 1, n))
        if lock_candidates:
            lock_count = min(len(lock_candidates), 2 + (1 if cfg["world"] >= 4 else 0) + (1 if cfg["is_boss"] else 0))
            for lp in rng.sample(lock_candidates, lock_count):
                forward[lp].kind = "locked"

    if cfg["use_ice"] and n >= 10:
        # Freeze 2..3 normal arrows at positions >= 3 so at least `ice` arrows escape before them
        frozen_candidates = [i for i in range(2, n) if forward[i].kind == "normal"]
        if frozen_candidates:
            freeze_count = min(len(frozen_candidates), 2 + (1 if cfg["world"] >= 4 else 0))
            for fp in rng.sample(frozen_candidates, freeze_count):
                max_possible_ice = min(4, fp)
                ice_val = rng.randint(max(1, min(2, max_possible_ice)), max_possible_ice)
                forward[fp].kind = "frozen"
                forward[fp].ice = ice_val

    # Shuffle display order so arrow index in array doesn't leak solution order!
    display_arrows = list(forward)
    rng.shuffle(display_arrows)

    ok, _, initial_open = forward_solve_greedy_and_stats(size, pillars, display_arrows)
    if not ok:
        return None

    # For harder levels (level > 10), avoid trivially wide-open boards if we can get tighter ones
    if cfg["level"] > 10 and initial_open > max(4, n // 2) and seed_offset < 12:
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
        }
        return boss_names.get(level_num, f"World {world} Boss")

    prefixes = [
        "Lotus", "Saffron", "Diya", "Chakra", "Peacock",
        "Banyan", "Temple", "Sandstone", "Monsoon", "Kite",
        "Raga", "Sitar", "Rangoli", "Palace", "Bazaar",
        "Zari", "Panna", "Neelam", "Indra", "Chola",
    ]
    suffixes = [
        "Step", "Gate", "Knot", "Maze", "Path",
        "Spiral", "Vault", "Lock", "Bridge", "Spark",
        "Orbit", "Weave", "Cross", "Flow", "Pulse",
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
    if cfg["is_boss"]:
        return "Boss Arena! Watch your hearts — precision earns 3 stars."
    if cfg["use_keys"] and cfg["use_ice"]:
        return "Peel outer layers to thaw ice and reach the Golden Key."
    if cfg["use_keys"]:
        return "Locate the Golden Key arrow's escape route first."
    return "Clear outer arrows first to open paths for inner arrows."


def write_gdscript(levels: List[dict], out_path: str) -> None:
    lines: List[str] = []
    lines.append("# Auto-generated and solver-verified by tools/generate_levels.py")
    lines.append("# Contains 100 mathematically verified 3D Arrow Escape levels across 5 Worlds.")
    lines.append("extends RefCounted")
    lines.append("class_name LevelDatabase")
    lines.append("")
    lines.append("const TOTAL_LEVELS := 100")
    lines.append("")
    lines.append("const WORLDS := [")
    for w in WORLDS:
        lines.append(
            f'\t{{"id": {w["id"]}, "name": "{w["name"]}", "subtitle": "{w["subtitle"]}", "music": "{w["music"]}"}},'
        )
    lines.append("]")
    lines.append("")
    lines.append("# Compact level dictionary:")
    lines.append("#   s: board size (4..7), w: world (1..5), b: boss (bool),")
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
    for num in range(1, 101):
        cfg = level_config(num)
        lvl = None
        for attempt in range(40):
            lvl = generate_puzzle(cfg, seed_offset=attempt)
            if lvl is not None:
                break
        if lvl is None:
            raise RuntimeError(f"Failed to generate solvable level {num}")

        # Double-check independently
        ok, order, initial_open = forward_solve_greedy_and_stats(
            lvl["size"], lvl["pillars"], lvl["arrows"]
        )
        if not ok or len(order) != len(lvl["arrows"]):
            raise RuntimeError(f"Verification failed on level {num}")

        # Check uniqueness of coordinates
        all_coords = set(lvl["pillars"])
        for a in lvl["arrows"]:
            if (a.x, a.y) in all_coords:
                raise RuntimeError(f"Overlap detected at level {num}: {(a.x, a.y)}")
            all_coords.add((a.x, a.y))

        generated.append(lvl)

    repo_root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_gd = os.path.join(repo_root, "scripts", "levels", "level_data.gd")
    write_gdscript(generated, out_gd)

    # Print summary
    min_arrows = min(len(l["arrows"]) for l in generated)
    max_arrows = max(len(l["arrows"]) for l in generated)
    key_levels = sum(1 for l in generated if any(a.kind == "key" for a in l["arrows"]))
    ice_levels = sum(1 for l in generated if any(a.kind == "frozen" for a in l["arrows"]))
    pillar_levels = sum(1 for l in generated if len(l["pillars"]) > 0)
    print(f"Generated & verified {len(generated)} levels -> {out_gd}")
    print(
        f"Arrows/level: {min_arrows}..{max_arrows} | "
        f"Pillar levels: {pillar_levels} | Key/Lock levels: {key_levels} | Ice levels: {ice_levels}"
    )


if __name__ == "__main__":
    main()
