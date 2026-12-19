extends Control

const ICONS := [preload("res://Assets/Cistern/skill0.png"),preload("res://Assets/Cistern/skill1.png"),preload("res://Assets/Cistern/skill2.png"),preload("res://Assets/Cistern/skill3.png")]
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

func _process(_delta: float) -> void:
	visible = GameManager.element >= 0
	if visible:
		queue_redraw()

func _draw() -> void:
	var e := GameManager.element
	if e<0:
		return
	var available := GameManager.unlocked[e]
	var cd := GameManager.remaining[e]
	draw_rect(Rect2(0,0,56,56),Color("#ae946d"))
	draw_texture_rect(ICONS[e],Rect2(2,2,52,52),false,Color.WHITE if available else Color("#62656a"))
	if cd>0:
		var poly := PackedVector2Array([Vector2(28,28)])
		var fraction: float = cd/GameManager.skill_delay(e)
		for i in range(33):
			var angle := -PI/2+TAU*fraction*i/32.0
			var v := Vector2.from_angle(angle)
			poly.append(Vector2(28,28)+v*(26.0/maxf(absf(v.x),absf(v.y))))
		if fraction>=0.999:
			draw_rect(Rect2(2,2,52,52),Color(0.02,0.05,0.10,0.78))
		elif fraction>0.001:
			draw_colored_polygon(poly,Color(0.02,0.05,0.10,0.78))
		draw_string(FONT,Vector2(0,37),str(ceili(cd)),HORIZONTAL_ALIGNMENT_CENTER,56,30,Color.WHITE)
	draw_rect(Rect2(1,39,17,16),Color("#16232c"))
	draw_string(FONT,Vector2(4,53),"Q",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#ffe2ac"))
	var text: String = GameManager.skill_name(e) if available else GameManager.tx("Ocakta aç", "Unlock at forge")
	draw_string_outline(FONT,Vector2(0,73),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,4,Color("#16232c"))
	draw_string(FONT,Vector2(0,73),text,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#f3e2c1"))
