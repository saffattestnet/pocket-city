class_name Minimap
extends Control
## Top-down minimap: roads, player (white), car (red), mission target
## (green/gold). World is 120x120 m centred on origin.

var player_pos := Vector3.ZERO
var car_pos := Vector3.ZERO
var target_pos := Vector3.ZERO
var target_color := Color(0.2, 0.9, 0.35)
var driving := false

func _ready() -> void:
	custom_minimum_size = Vector2(170, 170)
	mouse_filter = MOUSE_FILTER_IGNORE

func _to_map(p: Vector3) -> Vector2:
	var half := size / 2.0
	return half + Vector2(p.x, p.z) / 120.0 * size

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.14, 0.1, 0.82))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.5), false, 2.0)
	var road := Color(0.45, 0.45, 0.5)
	draw_rect(Rect2(size.x / 2 - 6, 0, 12, size.y), road)
	draw_rect(Rect2(0, size.y / 2 - 6, size.x, 12), road)
	draw_circle(_to_map(car_pos), 5.0, Color(0.9, 0.25, 0.25))
	draw_circle(_to_map(target_pos), 7.0, target_color)
	draw_arc(_to_map(target_pos), 10.0, 0, TAU, 24, target_color, 2.0)
	draw_circle(_to_map(player_pos), 5.0, Color.WHITE)
	draw_arc(_to_map(player_pos), 5.0, 0, TAU, 20, Color(0.1, 0.3, 0.9), 2.0)
