extends Node2D

const INK := Color("#101c27")
const SHADE := Color("#23313b")
const SLATE := Color("#384c53")
const EDGE := Color("#57706b")
const BRASS := Color("#ab8051")
const GOLD := Color("#ebc47e")
const JADE := Color("#27b2a3")
const LIGHT := Color("#96ffdc")
const CORE := Color("#edfff2")
var age := 0.0
var bell := AudioStreamPlayer.new()

func _ready() -> void:
	z_index = -1
	texture_filter = TEXTURE_FILTER_NEAREST
	bell.stream = preload("res://Assets/Audio/soul_stone.wav")
	bell.volume_db = -12
	add_child(bell)
	bell.play()

func _exit_tree() -> void:
	bell.stop()

func _process(delta: float) -> void:
	age += delta
	queue_redraw()

func block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(2*x, 2*y, 2*w, 2*h), color)

func _draw() -> void:
	var pulse := (1.0 + sin(age * 3.0)) * 0.5
	var flash := maxf(0, 1.0 - age / 1.1)
	var hover := roundi(sin(age * 2.6) * 2)
	var center := Vector2(0, -126 + 2 * hover)
	for i in range(6):
		draw_circle(center, 48 - i * 6, Color(JADE, 0.035 + pulse * 0.016 + flash * 0.045))
	# Two broken uprights frame the floating keystone.
	for side in [-1, 1]:
		draw_set_transform(Vector2.ZERO, 0, Vector2(side, 1))
		block(0,-43,14,37,INK)
		block(0,-42,13,35,SHADE)
		block(8,-47,7,36,INK)
		block(11,-52,5,13,INK)
		block(13,-55,3,5,INK)
		block(12,-51,3,9,SLATE)
		block(14,-54,1,5,EDGE)
		block(9,-46,4,34,SLATE)
		block(9,-46,1,26,EDGE)
		block(6,-43,3,4,BRASS)
		block(9,-47,3,3,GOLD)
		block(0,-40,6,2,BRASS)
		block(0,-40,4,1,GOLD)
		block(6,-36,1,22,INK)
		block(3,-35,1,2,JADE)
		block(2,-32,1,2,JADE)
		block(1,-30,1,1,LIGHT)
		block(10,-24,3,1,SHADE)
		block(9,-23,2,2,SHADE)
		block(0,-14,15,6,INK)
		block(0,-13,14,2,EDGE)
		block(0,-11,14,2,SLATE)
		block(0,-9,19,6,INK)
		block(0,-8,18,1,BRASS)
		block(0,-7,18,3,SHADE)
		block(0,-5,22,5,INK)
		block(0,-4,21,1,EDGE)
		block(0,-3,20,3,SLATE)
		block(10,-3,2,3,SHADE)
		block(15,-7,1,1,LIGHT)
	draw_set_transform(Vector2.ZERO)
	block(-1,-38,2,11,INK)
	block(-1,-27,2,8,LIGHT)
	block(-2,-18,4,1,JADE)
	# Faceted crystal, with a hollow diamond carved through the centre.
	for row in range(-12, 13):
		var w := 1 + floori((12 - abs(row)) * 0.75)
		var y := -63 + hover + row
		block(-w, y, 2*w, 1, INK)
		if w >= 2:
			block(1-w, y, w-1, 1, LIGHT if row < 0 else JADE)
			block(0, y, w-1, 1, JADE if row < 0 else Color("#276569"))
		if w >= 5:
			block(4-w, y, 2*w-8, 1, INK)
	block(-1, -66+hover, 2, 6, CORE)
	for i in range(14):
		var t := fposmod(age * 0.44 + i * 0.37, 1.0)
		var x := roundi(sin(i * 13.7 + t) * 20.0)
		block(x, -12-roundi(t*65), 1, 2, Color(LIGHT, sin(t * PI)))
	if flash > 0:
		draw_circle(center, 40 * flash, Color(CORE, flash * 0.48))
		draw_arc(center, 9 + (1-flash)*80, 0, TAU, 32, Color(LIGHT, flash), 2)
