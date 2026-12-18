class_name Player
extends CharacterBody3D
## On-foot character: capsule collider, simple articulated primitive body,
## walk/run relative to camera yaw, gravity, leg/arm swing while moving.

var speed_walk := 5.0
var speed_run := 9.0
var active := true
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _swing := 0.0

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.7
	shape.shape = capsule
	shape.position.y = 0.9
	add_child(shape)
	# Body parts (original primitive character, bright jacket for visibility).
	City.box(self, Vector3(0, 1.15, 0), Vector3(0.55, 0.75, 0.32), Color(0.95, 0.55, 0.15))
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	sphere.radial_segments = 12
	sphere.rings = 8
	sphere.material = City.mat(Color(0.92, 0.72, 0.55))
	head.mesh = sphere
	head.position.y = 1.78
	add_child(head)
	City.box(self, Vector3(0, 1.95, 0), Vector3(0.52, 0.14, 0.52), Color(0.15, 0.35, 0.8)) # cap
	_leg_l = _limb(Vector3(-0.16, 0.78, 0), Color(0.2, 0.25, 0.55))
	_leg_r = _limb(Vector3(0.16, 0.78, 0), Color(0.2, 0.25, 0.55))
	_arm_l = _limb(Vector3(-0.38, 1.45, 0), Color(0.95, 0.55, 0.15))
	_arm_r = _limb(Vector3(0.38, 1.45, 0), Color(0.95, 0.55, 0.15))

func _limb(pivot: Vector3, color: Color) -> Node3D:
	# Limb mesh hangs below its pivot so rotation.x swings it like a pendulum.
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.18, 0.75, 0.2)
	mesh.material = City.mat(color)
	mi.mesh = mesh
	var holder := Node3D.new()
	holder.position = pivot
	mi.position = Vector3(0, -0.36, 0)
	holder.add_child(mi)
	add_child(holder)
	return holder

func move(delta: float, input_vec: Vector2, cam_yaw: float, run: bool) -> void:
	if not active:
		return
	var dir := Vector3(input_vec.x, 0, input_vec.y).rotated(Vector3.UP, cam_yaw)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var speed := speed_run if run else speed_walk
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = -0.5
	move_and_slide()
	if dir.length() > 0.1:
		var target_yaw := atan2(dir.x, dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, minf(1.0, delta * 12.0))
		_swing += delta * (11.0 if run else 8.0)
	else:
		_swing = lerpf(_swing, roundf(_swing / PI) * PI, minf(1.0, delta * 8.0))
	var s := sin(_swing) * 0.65
	_leg_l.rotation.x = s
	_leg_r.rotation.x = -s
	_arm_l.rotation.x = -s * 0.8
	_arm_r.rotation.x = s * 0.8
