class_name Hud
extends CanvasLayer
## Touch HUD: left virtual joystick, right action buttons (context
## sensitive: ENTER/RUN on foot, GAS/BRAKE while driving), mission text,
## timer, speed/state, minimap, pause menu with restart.
## Keyboard also works for desktop testing (handled in main.gd).

signal action_pressed
signal restart_pressed
signal pause_toggled(paused: bool)

var joy_vec := Vector2.ZERO # x: strafe/steer, y: forward/back (up = -1)
var gas_held := false
var brake_held := false
var run_held := false

var _objective: Label
var _timer: Label
var _state: Label
var _action_btn: Button
var _gas_btn: Button
var _brake_btn: Button
var _run_btn: Button
var _pause_panel: PanelContainer
var _result: Label
var minimap: Minimap
var _joy_base: Control
var _joy_touch_id := -1
var _joy_knob: Panel
var _joy_center := Vector2.ZERO

func _ready() -> void:
	_objective = _label(Vector2(16, 12), 26)
	_timer = _label(Vector2(16, 48), 24)
	_state = _label(Vector2(16, 80), 22)
	_result = _label(Vector2(0, 150), 40)
	_result.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.grow_horizontal = Control.GROW_DIRECTION_BOTH
	minimap = Minimap.new()
	minimap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	minimap.position = Vector2(-186, 16)
	add_child(minimap)
	_joy_base = Control.new()
	_joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.position = Vector2(30, -230)
	_joy_base.size = Vector2(200, 200)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_joy_base)
	var base_panel := Panel.new()
	base_panel.size = Vector2(200, 200)
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(1, 1, 1, 0.14)
	bs.corner_radius_top_left = 100
	bs.corner_radius_top_right = 100
	bs.corner_radius_bottom_left = 100
	bs.corner_radius_bottom_right = 100
	base_panel.add_theme_stylebox_override("panel", bs)
	base_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(base_panel)
	_joy_knob = Panel.new()
	_joy_knob.size = Vector2(84, 84)
	_joy_knob.position = Vector2(58, 58)
	var ks := StyleBoxFlat.new()
	ks.bg_color = Color(1, 1, 1, 0.45)
	ks.corner_radius_top_left = 42
	ks.corner_radius_top_right = 42
	ks.corner_radius_bottom_left = 42
	ks.corner_radius_bottom_right = 42
	_joy_knob.add_theme_stylebox_override("panel", ks)
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)
	_action_btn = _button("ENTER CAR", Vector2(-190, -150), Vector2(160, 84))
	_action_btn.pressed.connect(func() -> void: action_pressed.emit())
	_run_btn = _button("RUN", Vector2(-190, -250), Vector2(160, 76))
	_run_btn.button_down.connect(func() -> void: run_held = true)
	_run_btn.button_up.connect(func() -> void: run_held = false)
	_gas_btn = _button("GAS", Vector2(-190, -390), Vector2(160, 110))
	_gas_btn.button_down.connect(func() -> void: gas_held = true)
	_gas_btn.button_up.connect(func() -> void: gas_held = false)
	_brake_btn = _button("BRAKE", Vector2(-370, -390), Vector2(160, 110))
	_brake_btn.button_down.connect(func() -> void: brake_held = true)
	_brake_btn.button_up.connect(func() -> void: brake_held = false)
	_gas_btn.visible = false
	_brake_btn.visible = false
	var pause_btn := _button("II", Vector2(-90, 200), Vector2(64, 56))
	pause_btn.pressed.connect(_toggle_pause)
	_build_pause_panel()

func _label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	add_child(l)
	return l

func _button(text: String, offset: Vector2, btn_size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.size = btn_size
	b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	b.position = offset
	b.add_theme_font_size_override("font_size", 26)
	b.modulate = Color(1, 1, 1, 0.88)
	add_child(b)
	return b

func _build_pause_panel() -> void:
	_pause_panel = PanelContainer.new()
	_pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	_pause_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_pause_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var vbox := VBoxContainer.new()
	_pause_panel.add_child(vbox)
	var title := Label.new()
	title.text = "Paused — Pocket City"
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)
	var help := Label.new()
	help.text = "Left stick: walk / steer\nDrag right side: camera\nENTER CAR / EXIT button, GAS + BRAKE to drive\nDesktop: WASD move, Shift run, E enter/exit,\nSpace brake, mouse drag camera, Esc pause"
	help.add_theme_font_size_override("font_size", 20)
	vbox.add_child(help)
	var resume := Button.new()
	resume.text = "Resume"
	resume.add_theme_font_size_override("font_size", 28)
	resume.pressed.connect(_toggle_pause)
	vbox.add_child(resume)
	var restart := Button.new()
	restart.text = "Restart mission"
	restart.add_theme_font_size_override("font_size", 28)
	restart.pressed.connect(func() -> void:
		_pause_panel.visible = false
		restart_pressed.emit())
	vbox.add_child(restart)
	_pause_panel.visible = false
	add_child(_pause_panel)

func _toggle_pause() -> void:
	_pause_panel.visible = not _pause_panel.visible
	pause_toggled.emit(_pause_panel.visible)

func set_driving(driving: bool, near_car: bool) -> void:
	_gas_btn.visible = driving
	_brake_btn.visible = driving
	_run_btn.visible = not driving
	_action_btn.text = "EXIT CAR" if driving else "ENTER CAR"
	_action_btn.visible = driving or near_car

func update_hud(objective: String, time_left: float, state_text: String, result_text: String) -> void:
	_objective.text = objective
	var t := int(ceil(time_left))
	_timer.text = "Time %d:%02d" % [t / 60, t % 60]
	_timer.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if time_left < 30.0 else Color.WHITE)
	_state.text = state_text
	_result.text = result_text
	minimap.queue_redraw()
	_joy_knob.position = Vector2(58, 58) + joy_vec * 52.0

func _input(event: InputEvent) -> void:
	# Virtual joystick on the left third of the screen.
	var vp := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and touch.position.x < vp.x * 0.38 and touch.position.y > vp.y * 0.35 and _joy_touch_id == -1:
			_joy_touch_id = touch.index
			_joy_center = touch.position
			joy_vec = Vector2.ZERO
		elif not touch.pressed and touch.index == _joy_touch_id:
			_joy_touch_id = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_touch_id:
			var offset := (drag.position - _joy_center) / 70.0
			joy_vec = offset.limit_length(1.0)
