extends Node3D
## Pocket City — original open-world prototype (Godot 4.3).
## Wires together city / player / vehicle / NPCs / mission / HUD and owns
## the third-person camera. Fully offline, no accounts/ads/network.
## Demo mode for the gameplay video: run with `-- --demo` and the game
## autopilots walk -> enter car -> pickup -> dropoff while saving frames
## to user://frames (used to render the submitted gameplay video).

var player: Player
var car: Vehicle
var mission: Mission
var hud: Hud
var camera: Camera3D
var npcs: Array[Npc] = []
var driving := false
var paused_game := false
var cam_yaw := 0.0
var cam_pitch := 0.5
var _result_text := ""
var _demo := false
var _demo_phase := 0
var _demo_time := 0.0
var _frame := 0
var _fps_accum := 0.0
var _fps_count := 0

func _ready() -> void:
	_demo = "--demo" in OS.get_cmdline_user_args()
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.15
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.72, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.82, 0.95)
	e.ambient_light_energy = 0.75
	e.fog_enabled = true
	e.fog_light_color = Color(0.6, 0.78, 0.95)
	e.fog_density = 0.004
	env.environment = e
	add_child(env)
	var city := City.new()
	add_child(city)
	city.build()
	player = Player.new()
	player.position = Vector3(10, 0.2, 14)
	add_child(player)
	car = Vehicle.new()
	car.position = Vector3(3.5, 0.2, 6)
	car.rotation.y = PI # nose toward -Z, toward pickup marker A
	add_child(car)
	mission = Mission.new()
	add_child(mission)
	mission.finished.connect(_on_mission_finished)
	_spawn_npcs()
	camera = Camera3D.new()
	camera.fov = 62.0
	add_child(camera)
	hud = Hud.new()
	add_child(hud)
	hud.action_pressed.connect(_toggle_car)
	hud.restart_pressed.connect(_restart)
	hud.pause_toggled.connect(func(p: bool) -> void: paused_game = p)
	if _demo:
		DirAccess.make_dir_recursive_absolute("user://frames")
		Engine.time_scale = 0.55

func _spawn_npcs() -> void:
	var ped_colors := [Color(0.3, 0.7, 0.9), Color(0.9, 0.4, 0.6), Color(0.4, 0.85, 0.45),
		Color(0.95, 0.8, 0.3), Color(0.65, 0.5, 0.9), Color(0.9, 0.6, 0.3)]
	# Pedestrians loop the sidewalk square around the central crossing.
	var sidewalk: Array[Vector3] = [Vector3(8.5, 0, 44), Vector3(8.5, 0, -44),
		Vector3(-8.5, 0, -44), Vector3(-8.5, 0, 44)]
	var sidewalk2: Array[Vector3] = [Vector3(44, 0, 8.5), Vector3(-44, 0, 8.5),
		Vector3(-44, 0, -8.5), Vector3(44, 0, -8.5)]
	for i in 6:
		var ped := Npc.make_pedestrian(ped_colors[i])
		add_child(ped)
		ped.setup(sidewalk if i % 2 == 0 else sidewalk2, i, 1.5 + 0.15 * i)
		ped.avoid_targets = [player, car]
		npcs.append(ped)
	# Traffic loops the road rectangle (right-hand lanes).
	var road_loop: Array[Vector3] = [Vector3(3.5, 0, 48), Vector3(3.5, 0, -48),
		Vector3(-48, 0, -3.5), Vector3(-3.5, 0, -48), Vector3(-3.5, 0, 48), Vector3(48, 0, 3.5)]
	var car_colors := [Color(0.25, 0.45, 0.9), Color(0.9, 0.75, 0.2), Color(0.35, 0.8, 0.5), Color(0.85, 0.85, 0.88)]
	for i in 4:
		var traffic := Npc.make_traffic_car(car_colors[i])
		add_child(traffic)
		traffic.setup(road_loop, i * 2, 8.0 + i)
		traffic.avoid_targets = [player, car]
		npcs.append(traffic)

func _restart() -> void:
	mission.restart()
	_result_text = ""
	paused_game = false

func _on_mission_finished(success: bool) -> void:
	_result_text = "DELIVERY COMPLETE!\nTime left: %ds" % int(mission.time_left) if success else "OUT OF TIME\nPause (II) -> Restart mission"

func _toggle_car() -> void:
	if driving:
		driving = false
		player.active = true
		player.visible = true
		player.collision_layer = 1
		player.collision_mask = 1
		player.global_position = car.global_position + car.global_transform.basis.x * 2.2 + Vector3(0, 0.2, 0)
		car.speed = 0.0
	elif player.global_position.distance_to(car.global_position) < 4.0:
		driving = true
		player.active = false
		player.visible = false
		player.collision_layer = 0
		player.collision_mask = 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		var vp := get_viewport().get_visible_rect().size
		if drag.position.x > vp.x * 0.38: # right side drag rotates camera
			cam_yaw -= drag.relative.x * 0.006
			cam_pitch = clampf(cam_pitch + drag.relative.y * 0.004, 0.08, 1.1)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			_toggle_car()
		elif event.keycode == KEY_ESCAPE:
			hud._toggle_pause()
		elif event.keycode == KEY_R:
			_restart()

func _keyboard_vec() -> Vector2:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.limit_length(1.0)

func _physics_process(delta: float) -> void:
	if paused_game:
		return
	var input_vec := hud.joy_vec
	var kb := _keyboard_vec()
	if kb.length() > 0.1:
		input_vec = kb
	var run := hud.run_held or Input.is_key_pressed(KEY_SHIFT)
	if _demo:
		input_vec = _demo_input(delta)
		run = true
	if driving:
		var throttle := 0.0
		if hud.gas_held or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			throttle = 1.0
		if hud.brake_held or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SPACE):
			throttle = -1.0
		var steer := input_vec.x
		if _demo:
			throttle = _demo_throttle
			steer = _demo_steer
		car.drive(delta, throttle, steer)
		player.global_position = car.global_position
	else:
		player.move(delta, input_vec, cam_yaw, run)
	for npc in npcs:
		npc.tick(delta)
	var actor := car.global_position if driving else player.global_position
	mission.tick(delta, actor)
	_update_camera(delta)
	_update_hud()
	_fps_accum += delta
	_fps_count += 1
	if _demo:
		_capture_frame()

var _demo_throttle := 0.0
var _demo_steer := 0.0

## Autopilot used only for the gameplay video: walk to car, enter, drive
## to pickup A, then to dropoff B, steering toward waypoints.
func _demo_input(delta: float) -> Vector2:
	_demo_time += delta
	match _demo_phase:
		0: # walk to the car
			var to_car := car.global_position - player.global_position
			to_car.y = 0
			if to_car.length() < 3.2:
				_toggle_car()
				_demo_phase = 1
				return Vector2.ZERO
			cam_yaw = lerp_angle(cam_yaw, atan2(-to_car.x, -to_car.z), delta * 2.0)
			return Vector2(0, -1)
		1, 2: # drive to pickup, then dropoff
			var target := mission.pickup if _demo_phase == 1 else mission.dropoff
			# Route via road centreline to avoid buildings: first align x to
			# the NS road, then drive along it.
			var waypoint := Vector3(3.5 if _demo_phase == 1 else -3.5, 0, target.z)
			if absf(car.global_position.z - target.z) > 4.0:
				target = waypoint
			var to_target := target - car.global_position
			to_target.y = 0
			var desired := atan2(to_target.x, to_target.z)
			var diff := wrapf(desired - car.rotation.y, -PI, PI)
			_demo_steer = clampf(-diff * 1.6, -1.0, 1.0)
			_demo_throttle = 1.0 if absf(diff) < 1.1 else -0.4
			if car.speed > 17.0:
				_demo_throttle = 0.0
			cam_yaw = lerp_angle(cam_yaw, car.rotation.y + PI, delta * 1.8)
			if mission.state == Mission.State.TO_DROPOFF and _demo_phase == 1:
				_demo_phase = 2
			if mission.state == Mission.State.DONE:
				_demo_phase = 3
				_demo_throttle = -1.0
			return Vector2(_demo_steer, 0)
		_:
			_demo_throttle = -1.0 if car.speed > 0.5 else 0.0
			if _demo_time > 150.0 or (mission.state == Mission.State.DONE and car.speed == 0.0 and _demo_time > 18.0):
				print("DEMO_DONE fps_avg=", _fps_count / maxf(_fps_accum, 0.001), " frames=", _frame)
				get_tree().quit()
			return Vector2.ZERO

func _capture_frame() -> void:
	_frame += 1
	if _frame % 2 == 0: # capture every 2nd physics frame
		var img := get_viewport().get_texture().get_image()
		img.save_png("user://frames/frame_%05d.png" % (_frame / 2))

func _update_camera(delta: float) -> void:
	var target := (car.global_position + Vector3(0, 1.6, 0)) if driving else (player.global_position + Vector3(0, 1.9, 0))
	var dist := 13.5 if driving else 8.5
	var offset := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch)) * dist
	var desired := target + offset
	desired.y = maxf(desired.y, 1.2)
	camera.global_position = camera.global_position.lerp(desired, minf(1.0, delta * 6.0)) if camera.global_position != Vector3.ZERO else desired
	camera.look_at(target, Vector3.UP)

func _update_hud() -> void:
	var near_car := player.global_position.distance_to(car.global_position) < 4.0
	hud.set_driving(driving, near_car)
	var state_text := "Driving  %d km/h" % car.kmh() if driving else ("Near car — ENTER CAR / E" if near_car else "On foot")
	hud.minimap.player_pos = player.global_position
	hud.minimap.car_pos = car.global_position
	hud.minimap.target_pos = mission.current_target()
	hud.minimap.target_color = Color(0.2, 0.9, 0.35) if mission.state == Mission.State.TO_PICKUP else Color(0.95, 0.75, 0.15)
	hud.minimap.driving = driving
	hud.update_hud(mission.objective_text(), mission.time_left, state_text, _result_text)
