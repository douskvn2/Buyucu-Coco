extends Control

const SHIELD_ICON := preload("res://Assets/Cistern/boon_shield.png")
const DOG_ICON := preload("res://Assets/Cistern/boon_dog.png")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

func _process(_delta: float) -> void:
	visible = GameManager.boon == 1 or GameManager.boon == 2
	if visible:
		queue_redraw()

func _draw() -> void:
	if GameManager.boon == 1:
		var active := GameManager.shield_active
		var cd := GameManager.shield_remaining
		var frame_col := Color("#a6e3c8") if active > 0.0 else Color("#ae946d")
		draw_rect(Rect2(0, 0, 56, 56), frame_col)
		draw_texture_rect(SHIELD_ICON, Rect2(2, 2, 52, 52), false, Color.WHITE)
		if active > 0.0:
			draw_rect(Rect2(2, 2, 52, 52), Color(0.65, 0.88, 0.78, 0.28))
			draw_string_outline(FONT, Vector2(0, 37), "%.1f" % active, HORIZONTAL_ALIGNMENT_CENTER, 56, 26, 4, Color("#101e28"))
			draw_string(FONT, Vector2(0, 37), "%.1f" % active, HORIZONTAL_ALIGNMENT_CENTER, 56, 26, Color("#f0e5c9"))
		elif cd > 0.0:
			draw_radial_cd(cd / GameManager.SHIELD_COOLDOWN, str(ceili(cd)))
		draw_rect(Rect2(1, 39, 17, 16), Color("#16232c"))
		draw_string(FONT, Vector2(4, 53), "F", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffe2ac"))
		var label := GameManager.tx("Aktif", "Active") if active > 0.0 else GameManager.tx("Kalkan", "Shield")
		draw_string_outline(FONT, Vector2(0, 73), label, HORIZONTAL_ALIGNMENT_CENTER, 56, 18, 4, Color("#16232c"))
		draw_string(FONT, Vector2(0, 73), label, HORIZONTAL_ALIGNMENT_CENTER, 56, 18, Color("#a6d1b9") if active > 0.0 else Color("#f3e2c1"))
	elif GameManager.boon == 2:
		var respawn := GameManager.dog_respawn
		draw_rect(Rect2(0, 0, 56, 56), Color("#ae946d"))
		draw_texture_rect(DOG_ICON, Rect2(2, 2, 52, 52), false, Color("#62656a") if respawn > 0.0 else Color.WHITE)
		if respawn > 0.0:
			draw_radial_cd(respawn / GameManager.DOG_RESPAWN, str(ceili(respawn)))
		else:
			draw_rect(Rect2(24, 39, 31, 16), Color("#16232c"))
			var hp_col := Color("#a6d1b9") if GameManager.dog_hp > 1 else Color("#e67c73")
			draw_string(FONT, Vector2(24, 52), "%d/%d" % [GameManager.dog_hp, GameManager.DOG_MAX_HITS], HORIZONTAL_ALIGNMENT_CENTER, 31, 16, hp_col)
		var label := GameManager.tx("Doğuyor", "Reviving") if respawn > 0.0 else GameManager.tx("Tazı", "Hound")
		draw_string_outline(FONT, Vector2(0, 73), label, HORIZONTAL_ALIGNMENT_CENTER, 56, 18, 4, Color("#16232c"))
		draw_string(FONT, Vector2(0, 73), label, HORIZONTAL_ALIGNMENT_CENTER, 56, 18, Color("#f3e2c1"))

func draw_radial_cd(fraction: float, text: String) -> void:
	var f := clampf(fraction, 0.0, 1.0)
	if f >= 0.999:
		draw_rect(Rect2(2, 2, 52, 52), Color(0.02, 0.05, 0.10, 0.78))
	elif f > 0.001:
		var poly := PackedVector2Array([Vector2(28, 28)])
		for i in range(33):
			var angle := -PI / 2.0 + TAU * f * i / 32.0
			var v := Vector2.from_angle(angle)
			poly.append(Vector2(28, 28) + v * (26.0 / maxf(absf(v.x), absf(v.y))))
		draw_colored_polygon(poly, Color(0.02, 0.05, 0.10, 0.78))
	draw_string(FONT, Vector2(0, 37), text, HORIZONTAL_ALIGNMENT_CENTER, 56, 30, Color.WHITE)
