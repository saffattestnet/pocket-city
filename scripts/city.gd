class_name City
extends Node3D
## Builds the whole original city block from primitives at startup.
## No external assets: every mesh is a BoxMesh/CylinderMesh with a flat
## colour material, which keeps draw calls low and licensing trivial.
## Layout: a 120x120 m block, one cross of roads (x=0 and z=0, 14 m wide),
## buildings in the four quadrants, sidewalks along the roads.

const WORLD := 60.0 # half-extent of the playable block, metres

static func mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m

static func box(parent: Node3D, pos: Vector3, size: Vector3, color: Color, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box_shape := BoxShape3D.new()
		box_shape.size = size
		shape.shape = box_shape
		body.add_child(shape)
		body.position = pos
		parent.add_child(body)
	return mi

static func cylinder(parent: Node3D, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 10
	mesh.material = mat(color)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi

func build() -> void:
	# Ground + roads + sidewalks (flat boxes, one static ground collider).
	box(self, Vector3(0, -0.55, 0), Vector3(WORLD * 2 + 40, 1, WORLD * 2 + 40), Color(0.35, 0.62, 0.35), true)
	box(self, Vector3(0, 0.01, 0), Vector3(14, 0.04, WORLD * 2), Color(0.16, 0.16, 0.18)) # road NS
	box(self, Vector3(0, 0.02, 0), Vector3(WORLD * 2, 0.04, 14), Color(0.16, 0.16, 0.18)) # road EW
	for s in [-1.0, 1.0]:
		box(self, Vector3(8.5 * s, 0.05, 0), Vector3(3, 0.1, WORLD * 2), Color(0.62, 0.62, 0.65))
		box(self, Vector3(0, 0.05, 8.5 * s), Vector3(WORLD * 2, 0.1, 3), Color(0.62, 0.62, 0.65))
	# Centre dashes.
	for i in range(-5, 6):
		if i != 0:
			box(self, Vector3(0, 0.05, i * 11.0), Vector3(0.35, 0.02, 3), Color(0.95, 0.85, 0.4))
			box(self, Vector3(i * 11.0, 0.05, 0), Vector3(3, 0.02, 0.35), Color(0.95, 0.85, 0.4))
	# Buildings: deterministic pseudo-random heights/colours per quadrant.
	var palette := [Color(0.85, 0.55, 0.4), Color(0.45, 0.6, 0.85), Color(0.9, 0.8, 0.55),
		Color(0.55, 0.8, 0.6), Color(0.8, 0.5, 0.65), Color(0.6, 0.65, 0.75)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	var idx := 0
	for qx in [-1.0, 1.0]:
		for qz in [-1.0, 1.0]:
			for bx in [20.0, 38.0, 52.0]:
				for bz in [20.0, 38.0, 52.0]:
					if bx == 52.0 and bz == 52.0:
						continue # leave a small park corner in each quadrant
					var w := rng.randf_range(9.0, 13.0)
					var d := rng.randf_range(9.0, 13.0)
					var h := rng.randf_range(8.0, 26.0)
					var pos := Vector3(bx * qx, h / 2.0, bz * qz)
					box(self, pos, Vector3(w, h, d), palette[idx % palette.size()], true)
					box(self, pos + Vector3(0, h / 2.0 + 0.3, 0), Vector3(w + 0.6, 0.6, d + 0.6), Color(0.3, 0.3, 0.35))
					_add_windows(pos, w, h, d)
					idx += 1
	# Props: lamps, trees, crates, barriers at block edge.
	for i in range(-4, 5):
		if i == 0:
			continue
		for s in [-1.0, 1.0]:
			_lamp(Vector3(8.5 * s, 0, i * 13.0))
			_lamp(Vector3(i * 13.0, 0, 8.5 * s))
			_tree(Vector3(11.5 * s, 0, i * 13.0 + 6.0))
			_tree(Vector3(i * 13.0 + 6.0, 0, 11.5 * s))
	for p in [Vector3(14, 0.6, 14), Vector3(-14, 0.6, 16), Vector3(16, 0.6, -14), Vector3(-16, 0.6, -16)]:
		box(self, p, Vector3(1.2, 1.2, 1.2), Color(0.7, 0.5, 0.3), true)
	# Perimeter walls keep the player inside the prototype block.
	for s in [-1.0, 1.0]:
		box(self, Vector3(WORLD * s, 2, 0), Vector3(1, 4, WORLD * 2), Color(0.4, 0.45, 0.5), true)
		box(self, Vector3(0, 2, WORLD * s), Vector3(WORLD * 2, 4, 1), Color(0.4, 0.45, 0.5), true)

func _add_windows(pos: Vector3, w: float, h: float, d: float) -> void:
	# Cheap emissive-looking window strips on two faces (no textures).
	var rows := int(h / 3.0)
	for r in range(1, rows):
		var y := r * 3.0
		box(self, Vector3(pos.x, y, pos.z + d / 2.0 + 0.03), Vector3(w * 0.8, 1.1, 0.05), Color(0.75, 0.88, 1.0))
		box(self, Vector3(pos.x + w / 2.0 + 0.03, y, pos.z), Vector3(0.05, 1.1, d * 0.8), Color(0.7, 0.84, 0.98))

func _lamp(pos: Vector3) -> void:
	cylinder(self, pos + Vector3(0, 2.2, 0), 0.09, 4.4, Color(0.25, 0.25, 0.28))
	box(self, pos + Vector3(0, 4.5, 0), Vector3(0.5, 0.25, 0.5), Color(1.0, 0.9, 0.55))

func _tree(pos: Vector3) -> void:
	cylinder(self, pos + Vector3(0, 1.0, 0), 0.18, 2.0, Color(0.45, 0.3, 0.18))
	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.3
	mesh.height = 2.6
	mesh.radial_segments = 10
	mesh.rings = 6
	mesh.material = mat(Color(0.2, 0.55, 0.25))
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 3.1, 0)
	add_child(mi)
