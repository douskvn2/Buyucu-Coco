extends Node2D

var marker := preload("res://Scripts/UnreadMarker.gd").new()
var hint := Label.new()

func prepare_prompt(words: String, marker_y: int) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(marker)
	marker.position.y = marker_y
	hint.text = words
	hint.add_theme_font_override("font", preload("res://Assets/Fonts/VT323-Regular.ttf"))
	hint.add_theme_font_size_override("font_size", 19)
	hint.add_theme_constant_override("outline_size", 4)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size.x = 176
	hint.position = Vector2(-88, marker_y - 40)
	hint.z_index = 5
	add_child(hint)
	hint.hide()

func can_interact(player: Node2D, distance: float) -> bool:
	var nearby := global_position.distance_to(player.global_position) < distance
	hint.visible = nearby
	return nearby
