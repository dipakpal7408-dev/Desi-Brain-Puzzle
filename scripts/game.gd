extends Node3D

const ArrowPieceScript = preload("res://scripts/arrow_piece.gd")
const BOARD_SIZE := 6
const CELL_SIZE := 1.25
const COLORS := [
    Color("#42d6ff"), Color("#ffbd4a"), Color("#ff668c"),
    Color("#8ee36b"), Color("#b18cff"), Color("#ffffff")
]

var arrows: Array[ArrowPiece] = []
var level := 1
var moves := 0
var removed := 0
var board_root: Node3D
var camera: Camera3D
var status_label: Label
var level_label: Label
var moves_label: Label
var overlay: Control
var next_button: Button

func _ready() -> void:
    _make_world()
    _make_ui()
    _load_level()

func _make_world() -> void:
    var world_env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#091326")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#a9c8ff")
    environment.ambient_light_energy = 0.65
    world_env.environment = environment
    add_child(world_env)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-52, -28, 0)
    key_light.light_energy = 1.5
    add_child(key_light)

    camera = Camera3D.new()
    camera.position = Vector3(0, 10.5, 10.5)
    camera.rotation_degrees = Vector3(-42, 0, 0)
    camera.fov = 48
    camera.current = true
    add_child(camera)

    board_root = Node3D.new()
    add_child(board_root)

func _make_ui() -> void:
    var canvas := CanvasLayer.new()
    add_child(canvas)
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    canvas.add_child(ui)

    level_label = Label.new()
    level_label.position = Vector2(24, 24)
    level_label.add_theme_font_size_override("font_size", 30)
    level_label.add_theme_color_override("font_color", Color.WHITE)
    ui.add_child(level_label)

    moves_label = Label.new()
    moves_label.position = Vector2(24, 66)
    moves_label.add_theme_font_size_override("font_size", 20)
    moves_label.add_theme_color_override("font_color", Color("#a9c8ff"))
    ui.add_child(moves_label)

    status_label = Label.new()
    status_label.anchor_left = 0.08
    status_label.anchor_right = 0.92
    status_label.anchor_top = 0.82
    status_label.anchor_bottom = 0.90
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 21)
    status_label.add_theme_color_override("font_color", Color("#ffffff"))
    ui.add_child(status_label)

    var restart_button := Button.new()
    restart_button.text = "↻ RESTART"
    restart_button.anchor_left = 0.08
    restart_button.anchor_right = 0.47
    restart_button.anchor_top = 0.91
    restart_button.anchor_bottom = 0.97
    restart_button.add_theme_font_size_override("font_size", 20)
    restart_button.pressed.connect(_restart_level)
    ui.add_child(restart_button)

    next_button = Button.new()
    next_button.text = "NEXT LEVEL  →"
    next_button.anchor_left = 0.53
    next_button.anchor_right = 0.92
    next_button.anchor_top = 0.91
    next_button.anchor_bottom = 0.97
    next_button.add_theme_font_size_override("font_size", 20)
    next_button.disabled = true
    next_button.pressed.connect(_next_level)
    ui.add_child(next_button)

    overlay = ui

func _load_level() -> void:
    for child in board_root.get_children():
        child.queue_free()
    arrows.clear()
    moves = 0
    removed = 0
    _build_board()
    _spawn_level_arrows()
    _update_ui()
    next_button.disabled = true
    status_label.text = "Tap an arrow with a clear path to the edge."

func _build_board() -> void:
    var base := MeshInstance3D.new()
    var base_mesh := BoxMesh.new()
    base_mesh.size = Vector3(BOARD_SIZE * CELL_SIZE + 0.25, 0.28, BOARD_SIZE * CELL_SIZE + 0.25)
    base.mesh = base_mesh
    var base_mat := StandardMaterial3D.new()
    base_mat.albedo_color = Color("#182944")
    base_mat.metallic = 0.25
    base_mat.roughness = 0.45
    base.material_override = base_mat
    base.position.y = -0.22
    board_root.add_child(base)

    for row in range(BOARD_SIZE):
        for col in range(BOARD_SIZE):
            var tile := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(CELL_SIZE - 0.055, 0.12, CELL_SIZE - 0.055)
            tile.mesh = mesh
            var mat := StandardMaterial3D.new()
            mat.albedo_color = Color("#263e60") if (row + col) % 2 == 0 else Color("#203653")
            mat.roughness = 0.7
            tile.material_override = mat
            tile.position = _cell_to_world(Vector2i(col, row)) + Vector3(0, -0.035, 0)
            board_root.add_child(tile)

func _spawn_level_arrows() -> void:
    # Fixed handcrafted layouts; every arrow occupies one grid cell.
    var layouts: Array = [
        [[0,0,1,0],[2,0,0,1],[4,0,0,1],[1,1,0,1],[3,1,1,0],[5,1,0,-1],[0,3,1,0],[2,3,0,-1],[4,3,0,1],[1,5,1,0],[3,5,1,0],[5,5,0,-1]],
        [[0,0,1,0],[1,0,0,1],[3,0,0,1],[5,0,0,1],[0,2,0,-1],[2,2,1,0],[4,2,0,-1],[1,4,1,0],[3,4,1,0],[5,4,0,1],[0,5,1,0],[4,5,0,-1]],
        [[1,0,1,0],[3,0,0,1],[5,1,0,-1],[0,2,1,0],[2,2,0,-1],[4,2,0,1],[1,3,0,1],[3,3,1,0],[5,3,0,1],[0,5,1,0],[2,5,1,0],[4,5,0,-1]]
    ]
    var layout: Array = layouts[(level - 1) % layouts.size()]
    for i in range(layout.size()):
        var item: Array = layout[i]
        var cell := Vector2i(int(item[0]), int(item[1]))
        var dir := Vector2i(int(item[2]), int(item[3]))
        var piece := ArrowPieceScript.new() as ArrowPiece
        board_root.add_child(piece)
        piece.setup(cell, dir, _cell_to_world(cell) + Vector3(0, 0.12, 0), COLORS[i % COLORS.size()])
        piece.selected.connect(_on_arrow_selected)
        arrows.append(piece)

func _cell_to_world(cell: Vector2i) -> Vector3:
    var offset := float(BOARD_SIZE - 1) * CELL_SIZE / 2.0
    return Vector3(float(cell.x) * CELL_SIZE - offset, 0, float(cell.y) * CELL_SIZE - offset)

func _can_escape(piece: ArrowPiece) -> bool:
    var cell := piece.grid_cell + piece.direction
    while cell.x >= 0 and cell.x < BOARD_SIZE and cell.y >= 0 and cell.y < BOARD_SIZE:
        for other in arrows:
            if is_instance_valid(other) and other != piece and other.grid_cell == cell and not other.moving:
                return false
        cell += piece.direction
    return true

func _on_arrow_selected(piece: ArrowPiece) -> void:
    if not is_instance_valid(piece) or piece.moving:
        return
    if _can_escape(piece):
        moves += 1
        removed += 1
        arrows.erase(piece)
        piece.escape(BOARD_SIZE, CELL_SIZE)
        status_label.text = "Nice move! The path was clear."
        _update_ui()
        if removed >= 12:
            status_label.text = "LEVEL COMPLETE! Press Next Level."
            next_button.disabled = false
    else:
        status_label.text = "Blocked! Try another arrow."
        var tween := create_tween()
        var original := piece.position
        tween.tween_property(piece, "position:x", original.x + 0.10, 0.06)
        tween.tween_property(piece, "position:x", original.x - 0.10, 0.06)
        tween.tween_property(piece, "position:x", original.x, 0.06)

func _restart_level() -> void:
    _load_level()

func _next_level() -> void:
    if removed < 12:
        status_label.text = "Clear all arrows before moving on."
        return
    level += 1
    _load_level()

func _update_ui() -> void:
    level_label.text = "DESI BRAIN  •  LEVEL %d" % level
    moves_label.text = "Moves: %d     Arrows left: %d" % [moves, 12 - removed]