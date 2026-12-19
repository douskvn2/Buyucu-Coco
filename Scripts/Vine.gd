extends Node2D

@export var length := 192
const STRAND := preload("res://Assets/Cistern/vine.png")

func _ready() -> void:
	add_to_group("climbable")
	z_index = -1

func _draw() -> void:
	for y in range(0, length, 52):
		draw_texture_rect(STRAND, Rect2(-15,y,30,54), false)
