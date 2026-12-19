extends Node2D

const ART := preload("res://Assets/Cistern/soldier_wounded.png")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

var marker := preload("res://Scripts/UnreadMarker.gd").new()
var talked := false:
	set(value):
		talked = value
		if value:
			marker.consume()
var nearby := false
var elapsed := 0.0
var art := Sprite2D.new()
var sign_label := Label.new()

func _ready() -> void:
	z_index = 1
	marker.position.y = -96
	add_child(marker)
	art.texture = ART
	art.scale = Vector2(1.85, 1.85)
	art.position.y = -ART.get_height() * art.scale.y / 2.0
	add_child(art)
	sign_label.text = GameManager.tx("[E] Yaralı nöbetçi", "[E] Wounded guard")
	sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_label.size = Vector2(180, 28)
	sign_label.position = Vector2(-90, -82)
	sign_label.add_theme_font_override("font", FONT)
	sign_label.add_theme_font_size_override("font_size", 20)
	sign_label.add_theme_color_override("font_color", Color("#f0e5c9"))
	sign_label.add_theme_color_override("font_outline_color", Color("#101e28"))
	sign_label.add_theme_constant_override("outline_size", 4)
	add_child(sign_label)

func _process(delta: float) -> void:
	elapsed += delta
	# Heavy, slow wounded breathing motion
	var breath := sin(elapsed * 2.1)
	art.scale = Vector2(1.85, 1.85 + breath * 0.035)
	art.position.y = -ART.get_height() * art.scale.y / 2.0
	sign_label.modulate = Color("#ffe7a8") if nearby else Color(0.94, 0.90, 0.79, 0.78 if not talked else 0.45)
	sign_label.text = GameManager.tx("[E] Dinle", "[E] Listen") if nearby else GameManager.tx("[E] Yaralı nöbetçi", "[E] Wounded guard")
	queue_redraw()

func _draw() -> void:
	# Soft warm flickering glow around the soldier's floor lantern
	var flicker := 0.85 + 0.15 * sin(elapsed * 11.0) * cos(elapsed * 4.3)
	var lantern := Vector2(31.0, -9.0)
	draw_circle(lantern, 26.0 * flicker, Color(0.96, 0.74, 0.36, 0.14 * flicker))
	draw_circle(lantern, 12.0 * flicker, Color(1.0, 0.88, 0.56, 0.24 * flicker))
