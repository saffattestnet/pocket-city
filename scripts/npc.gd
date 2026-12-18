class_name Npc
extends Node3D
## Ambient life: pedestrians loop the sidewalks, traffic cars loop the
## road rectangle. Both follow fixed waypoint loops that stay on
## sidewalks/roads, so they never clip buildings; traffic also slows
## when the player or player car is close ahead (basic avoidance).

var waypoints: Array[Vector3] = []
var speed := 1.6
var is_car := false
var avoid_targets: Array[Node3D] = []
var _next := 0
var _swing := 0.0
var _legs: Array[Node3D] = []

static func make_pedestrian(color: Color) -> Npc:
	var npc := Npc.new()
	City.box(npc, Vector3(0, 1.1, 0), Vector3(0.5, 0.72, 0.3), color)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	sphere.radial_segments = 10
	sphere.rings = 6
	sphere.material = City.mat(Color(0.9, 0.7, 0.55))
	head.mesh = sphere
	head.position.y = 1.72
	npc.add_child(head)
	for sx in [-0.15, 0.15]:
		var holder := Node3D.new()
		holder.position = Vector3(sx, 0.75, 0)
		var leg := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.17, 0.72, 0.19)
		mesh.material = City.mat(Color(0.3, 0.3, 0.35))
		leg.mesh = mesh
		leg.position.y = -0.35
		holder.add_child(leg)
		npc.add_child(holder)
		npc._legs.append(holder)
	return npc

static func make_traffic_car(color: Color) -> Npc:
	var npc := Npc.new()
	npc.is_car = true
	npc.speed = 9.0
	City.box(npc, Vector3(0, 0.62, 0), Vector3(1.85, 0.6, 4.0), color)
	City.box(npc, Vector3(0, 1.1, -0.2), Vector3(1.6, 0.52, 1.9), Color(0.12, 0.16, 0.22))
	for wx in [-0.92, 0.92]:
		for wz in [-1.3, 1.3]:
			var wheel := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.36
			cyl.bottom_radius = 0.36
			cyl.height = 0.28
			cyl.radial_segments = 12
			cyl.material = City.mat(Color(0.08, 0.08, 0.09))
			wheel.mesh = cyl
			wheel.rotation.z = PI / 2.0
			wheel.position = Vector3(wx, 0.36, wz)
			npc.add_child(wheel)
	return npc

func setup(points: Array[Vector3], start_index: int, move_speed: float) -> void:
	waypoints = points
	_next = start_index % points.size()
	speed = move_speed
	position = points[(start_index + points.size() - 1) % points.size()]

func tick(delta: float) -> void:
	if waypoints.is_empty():
		return
	var target := waypoints[_next]
	var to_target := target - position
	to_target.y = 0.0
	if to_target.length() < 1.2:
		_next = (_next + 1) % waypoints.size()
		return
	var dir := to_target.normalized()
	var current_speed := speed
	# Basic avoidance: slow/stop if a target is close in front.
	for t in avoid_targets:
		if t == null or not t.visible:
			continue
		var rel := t.global_position - global_position
		rel.y = 0.0
		if rel.length() < (7.0 if is_car else 2.2) and dir.dot(rel.normalized()) > 0.55:
			current_speed = 0.0 if is_car else speed * 0.25
	position += dir * current_speed * delta
	rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * (2.2 if is_car else 6.0)))
	if not is_car and current_speed > 0.1:
		_swing += delta * 7.0
		_legs[0].rotation.x = sin(_swing) * 0.55
		_legs[1].rotation.x = -sin(_swing) * 0.55
