class_name Mission
extends Node3D
## One complete delivery mission: pick up at marker A, deliver to marker B
## before the timer ends. States: TO_PICKUP -> TO_DROPOFF -> DONE/FAILED.
## To add a second mission: create another Mission, set pickup/dropoff,
## and chain it from main.gd when `finished` fires.

signal finished(success: bool)

enum State { TO_PICKUP, TO_DROPOFF, DONE, FAILED }

var pickup := Vector3(4, 0, -34)
var dropoff := Vector3(-4, 0, 38)
var time_limit := 180.0
var state: State = State.TO_PICKUP
var time_left := 180.0
var _marker_a: MeshInstance3D
var _marker_b: MeshInstance3D
var _package: MeshInstance3D
var _pulse := 0.0

func _ready() -> void:
	_marker_a = _make_marker(pickup, Color(0.2, 0.9, 0.35))
	_marker_b = _make_marker(dropoff, Color(0.95, 0.75, 0.15))
	_marker_b.visible = false
	_package = City.box(self, pickup + Vector3(0, 0.45, 0), Vector3(0.7, 0.7, 0.7), Color(0.75, 0.55, 0.3))
	City.box(_package, Vector3(0, 0.36, 0), Vector3(0.74, 0.08, 0.2), Color(0.5, 0.35, 0.18))

func _make_marker(pos: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 2.2
	cyl.bottom_radius = 2.2
	cyl.height = 6.0
	cyl.radial_segments = 24
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, 0.35)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cyl.material = m
	mi.mesh = cyl
	mi.position = pos + Vector3(0, 3, 0)
	add_child(mi)
	return mi

func restart() -> void:
	state = State.TO_PICKUP
	time_left = time_limit
	_marker_a.visible = true
	_marker_b.visible = false
	_package.visible = true

func current_target() -> Vector3:
	return pickup if state == State.TO_PICKUP else dropoff

func objective_text() -> String:
	match state:
		State.TO_PICKUP:
			return "Pick up the package at the green marker"
		State.TO_DROPOFF:
			return "Deliver the package to the gold marker"
		State.DONE:
			return "Delivery complete!"
		_:
			return "Out of time — tap Restart"

## actor_pos: player position on foot, or car position while driving.
func tick(delta: float, actor_pos: Vector3) -> void:
	_pulse += delta * 3.0
	var s := 1.0 + sin(_pulse) * 0.08
	_marker_a.scale = Vector3(s, 1, s)
	_marker_b.scale = Vector3(s, 1, s)
	if _package.visible:
		_package.rotation.y += delta * 1.5
	if state == State.DONE or state == State.FAILED:
		return
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		state = State.FAILED
		finished.emit(false)
		return
	var flat := Vector2(actor_pos.x, actor_pos.z)
	if state == State.TO_PICKUP and flat.distance_to(Vector2(pickup.x, pickup.z)) < 2.6:
		state = State.TO_DROPOFF
		_marker_a.visible = false
		_package.visible = false
		_marker_b.visible = true
	elif state == State.TO_DROPOFF and flat.distance_to(Vector2(dropoff.x, dropoff.z)) < 3.0:
		state = State.DONE
		_marker_b.visible = false
		finished.emit(true)
