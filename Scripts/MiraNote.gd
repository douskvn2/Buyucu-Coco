extends "res://Scripts/StoryProp.gd"

func _ready() -> void:
	prepare_prompt(GameManager.tx("[E] Notu oku", "[E] Read note"), -58)

func _draw() -> void:
	draw_texture_rect(preload("res://Assets/UI/mira_scroll.png"), Rect2(-18, -35, 31, 36), false)
