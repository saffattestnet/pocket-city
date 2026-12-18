class_name Vehicle
extends CharacterBody3D
## Drivable car with simple kinematic "arcade physics": acceleration,
## braking/reverse, speed-sensitive steering, drag and rolling friction.
## Kinematic (not VehicleBody3D) so it can never flip or soft-lock the
## mission — a deliberate prototype choice, noted in the README.
## To add a second car: instance this class again with a different colour
## and start position in main.gd; driving logic is fully self-contained.

var color := Color(0.85, 0.2, 0.2)
var speed := 0.0 # signed m/s along facing
var max_speed := 26.0
var max_reverse := 9.0
var accel := 14.0
var brake := 26.0
var _wheels: Array[MeshInstance3D] = []
var _front_pivots: Array[Node3D] = []

func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.9, 1.1, 4.2)
	shape.shape = box_shape
	shape.position.y = 0.75
	add_child(shape)
	City.box(self, Vector3(0, 0.62, 0), Vector3(1.9, 0.62, 4.2), color) # body
	City.box(self, Vector3(0, 1.12, -0.25), Vector3(1.65, 0.55, 2.0), Color(0.12, 0.16, 0.22)) # cabin glass
	City.box(self, Vector3(0, 0.5, 2.12), Vector3(1.7, 0.28, 0.08), Color(0.15, 0.15, 0.17)) # grille
	for sx in [-0.62, 0.62]:
		City.box(self, Vector3(sx, 0.68, 2.12), Vector3(0.42, 0.2, 0.06), Color(1.0, 0.95, 0.7)) # headlights
		City.box(self, Vector3(sx, 0.68, -2.12), Vector3(0.42, 0.2, 0.06), Color(0.9, 0.15, 0.15)) # tail lights
	for wx in [-0.95, 0.95]:
		for wz in [-1.35, 1.35]:
			var pivot := Node3D.new()
			pivot.position = Vector3(wx, 0.38, wz)
			add_child(pivot)
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.38
			cyl.bottom_radius = 0.38
			cyl.height = 0.3
			cyl.radial_segments = 14
			cyl.material = City.mat(Color(0.08, 0.08, 0.09))
			wheel.mesh = cyl
			wheel.rotation.z = PI / 2.0
			pivot.add_child(wheel)
			_wheels.append(wheel)
			if wz > 0.0:
				_front_pivots.append(pivot)

## throttle: -1..1 (gas/brake-reverse), steer: -1..1 (left..right)
func drive(delta: float, throttle: float, steer: float) -> void:
	if throttle > 0.05:
		speed = minf(speed + accel * throttle * delta, max_speed)
	elif throttle < -0.05:
		if speed > 0.5:
			speed = maxf(speed - brake * delta, 0.0) # brake first
		else:
			speed = maxf(speed + accel * 0.6 * throttle * delta, -max_reverse)
	else:
		speed = move_toward(speed, 0.0, 4.0 * delta) # drag / rolling friction
	# Steering only bites while moving; less lock at high speed.
	var steer_amount := steer * clampf(absf(speed) / 8.0, 0.0, 1.0) * (1.15 - clampf(absf(speed) / max_speed, 0.0, 0.55))
	rotation.y -= steer_amount * delta * signf(speed if speed != 0.0 else 1.0)
	var forward := -global_transform.basis.z * -1.0 # car model faces +Z
	velocity = forward * speed
	velocity.y = -2.0 if is_on_floor() else velocity.y - 22.0 * delta
	move_and_slide()
	for i in get_slide_collision_count():
		if absf(get_slide_collision(i).get_normal().y) < 0.5 and absf(speed) > 3.0:
			speed *= 0.55 # scrape a wall: lose speed, never wedge
			break
	for pivot in _front_pivots:
		pivot.rotation.y = -steer * 0.45
	for wheel in _wheels:
		wheel.rotate_object_local(Vector3.UP, speed * delta / 0.38)

func kmh() -> int:
	return int(absf(speed) * 3.6)
