extends StaticBody3D
class_name ArrowPiece

signal selected(piece: ArrowPiece)

var grid_cell: Vector2i
var direction: Vector2i
var moving := false
var shaft_material: StandardMaterial3D

func setup(cell: Vector2i, dir: Vector2i, world_position: Vector3, color: Color) -> void:
    grid_cell = cell
    direction = dir
    position = world_position
    shaft_material = StandardMaterial3D.new()
    shaft_material.albedo_color = color
    shaft_material.metallic = 0.18
    shaft_material.roughness = 0.28

    var shaft := MeshInstance3D.new()
    var shaft_mesh := BoxMesh.new()
    shaft_mesh.size = Vector3(0.19, 0.19, 0.62)
    shaft.mesh = shaft_mesh
    shaft.material_override = shaft_material
    shaft.position = Vector3(0, 0.23, -0.04)
    add_child(shaft)

    var head := MeshInstance3D.new()
    var head_mesh := CylinderMesh.new()
    head_mesh.top_radius = 0.0
    head_mesh.bottom_radius = 0.31
    head_mesh.height = 0.48
    head_mesh.radial_segments = 4
    head.mesh = head_mesh
    head.material_override = shaft_material
    head.rotation.x = PI / 2.0
    head.position = Vector3(0, 0.23, 0.46)
    add_child(head)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(0.72, 0.65, 1.02)
    collision.shape = shape
    collision.position = Vector3(0, 0.22, 0.12)
    add_child(collision)

    rotation.y = _rotation_for_direction(direction)
    input_ray_pickable = true

func _rotation_for_direction(dir: Vector2i) -> float:
    if dir == Vector2i(0, -1):
        return PI
    if dir == Vector2i(1, 0):
        return PI / 2.0
    if dir == Vector2i(0, 1):
        return 0.0
    return -PI / 2.0

func _input_event(_camera: Camera3D, event: InputEvent, _event_position: Vector3, _normal: Vector3, _shape_idx: int) -> void:
    if moving:
        return
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        selected.emit(self)
    elif event is InputEventScreenTouch and event.pressed:
        selected.emit(self)

func escape(board_size: int, cell_size: float) -> void:
    moving = true
    var distance := float(board_size + 3) * cell_size
    var travel := Vector3(direction.x, 0, direction.y) * distance
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
    tween.tween_property(self, "position", position + travel, 0.55)
    tween.tween_callback(queue_free)