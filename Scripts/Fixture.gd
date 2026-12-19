extends Node2D

@export var forge := false

var marker: Node2D

func mark_used() -> void:
	if marker:
		marker.consume()

func _ready() -> void:
	if forge:
		marker = preload("res://Scripts/UnreadMarker.gd").new()
		marker.position.y = -126
		add_child(marker)

func _draw() -> void:
	if forge:
		draw_rect(Rect2(-34,-11,68,11),Color("#26323b"))
		draw_rect(Rect2(-24,-42,48,31),Color("#4b5355"))
		draw_rect(Rect2(-19,-36,38,22),Color("#26343b"))
		for i in range(4):
			draw_rect(Rect2(-14+i*8,-30,4,12),Color("#dea96b"))
		draw_rect(Rect2(-34,-47,68,7),Color("#c39466"))
		draw_rect(Rect2(-26,-55,53,8),Color("#42545a"))
		draw_texture_rect(preload("res://Assets/Cistern/rune.png"),Rect2(-10,-83,20,25),false)
	else:
		draw_rect(Rect2(-4,-128,8,128),Color("#333b42"))
		draw_rect(Rect2(-2,-126,3,124),Color("#796753"))
		draw_rect(Rect2(-3,-130,31,5),Color("#928062"))
		draw_rect(Rect2(19,-126,3,11),Color("#484349"))
		draw_rect(Rect2(13,-115,16,23),Color("#393742"))
		draw_rect(Rect2(16,-111,10,14),Color("#d89e65"))
		draw_rect(Rect2(18,-109,4,9),Color("#ffe0a0"))
		draw_rect(Rect2(11,-115,20,3),Color("#9a855e"))
