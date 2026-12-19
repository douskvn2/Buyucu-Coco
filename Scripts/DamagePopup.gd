extends Node2D

const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

var text := ""
var color := Color.WHITE
var font_size := 23
var vx := 0.0
var age := 0.0

func setup(world_pos: Vector2, amount: float, col: Color, big := false, small := false) -> void:
	var txt := str(int(round(amount))) if absf(amount - round(amount)) < 0.05 else ("%.1f" % amount)
	if big:
		txt += "!"
	text = txt
	color = col
	font_size = 27 if big else (19 if small else 23)
	global_position = world_pos + Vector2(randf_range(-16.0, 16.0), randf_range(-8.0, 4.0))
	vx = randf_range(-16.0, 16.0)
	z_index = 12
	queue_redraw()

func _process(delta: float) -> void:
	if GameManager.modal or GameManager.busy:
		return
	age += delta
	if age >= 0.85:
		queue_free()
		return
	position += Vector2(vx * delta, -46.0 * delta)
	queue_redraw()

func _draw() -> void:
	var alpha := clampf(1.0 - maxf(0.0, age - 0.45) / 0.40, 0.0, 1.0)
	var pos := Vector2(-30.0, 0.0)
	draw_string_outline(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 60, font_size, 4, Color(0.05, 0.08, 0.12, alpha))
	draw_string(FONT, pos, text, HORIZONTAL_ALIGNMENT_CENTER, 60, font_size, Color(color.r, color.g, color.b, alpha))
