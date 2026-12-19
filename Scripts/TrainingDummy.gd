extends Node2D

signal damaged(amount: float, element: int, is_burn: bool)

const ART := preload("res://Assets/Cistern/dummy.png")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

var hit_height := 48.0
var hit_radius := 36.0
var hp := 999999.0
var enrage_timer := 0.0

var burn_left := 0.0
var burn_tick := 0.0
var burn_damage := 0.0
var chilled := 0.0
var wind := preload("res://Scripts/WindLift.gd").new()
var frozen := 0.0
var flash := 0.0
var rest_position: Vector2
var wobble := 0.0
var wobble_dir := 1.0
var phase := 0.0
var art := Sprite2D.new()
var popups: Array[Dictionary] = []

func _ready() -> void:
	rest_position = position
	add_to_group("foes")
	art.texture = ART
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.centered = true
	art.offset = Vector2(0.0, -ART.get_height() * 0.5)
	art.position = Vector2.ZERO
	add_child(art)
	z_index = 2

func _physics_process(delta: float) -> void:
	if GameManager.modal or GameManager.busy:
		return
	wind.advance(self, delta)
	phase += delta
	if burn_left > 0.0:
		burn_tick -= minf(delta, burn_left)
		burn_left = maxf(0.0, burn_left - delta)
		while burn_tick <= 0.0001:
			burn_tick += 0.5
			_apply_damage(burn_damage, 0, true)
			if burn_left <= 0.0:
				break
	if frozen > 0.0:
		frozen = maxf(0.0, frozen - delta)
	chilled = maxf(0.0, chilled - delta)
	flash = maxf(0.0, flash - delta)
	wobble = maxf(0.0, wobble - delta * 3.8)
	art.rotation = sin(wobble * 24.0) * 0.24 * wobble * wobble_dir
	if frozen > 0.0:
		art.modulate = Color("#83c8f3")
	elif flash > 0.0:
		art.modulate = Color("#ffe2be")
	elif chilled > 0.0:
		art.modulate = Color("#94daf7")
	elif burn_left > 0.0:
		art.modulate = Color("#ffa47a")
	else:
		art.modulate = Color.WHITE
	var next_popups: Array[Dictionary] = []
	for pop in popups:
		var age: float = float(pop["age"]) + delta
		if age < 0.85:
			pop["age"] = age
			var pos: Vector2 = pop["pos"]
			pop["pos"] = pos + Vector2(float(pop["vx"]) * delta, -46.0 * delta)
			next_popups.append(pop)
	popups = next_popups
	queue_redraw()

func receive_spell(element: int, power: int, special := false, shot_direction := 1.0) -> void:
	match element:
		0:
			if burn_left <= 0.0:
				burn_tick = 0.5
			burn_left = maxf(burn_left, 3.0 if special else 2.0)
			burn_damage = 1.5 * power
			_apply_damage((16.0 if special else 9.0) + 3.0 * power, 0, false, special)
		1:
			var ice_dur := 1.0 + 0.25 * power
			chilled = ice_dur
			if special:
				frozen = ice_dur
				AudioManager.cue(&"freeze", global_position, -12.0, 900.0, AudioManager.Layer.ACTION, 0.08)
			_apply_damage((8.0 + 4.0 * power) if special else (8.0 + 3.0 * power), 1, false, special)
		2:
			_apply_damage(15.0 + 5.0 * power, 2, false, special)

		3:
			if special:
				wind.begin(self, power, hit_height)
			else:
				wind.push(self, power, shot_direction, 18, rest_position.x - 36, rest_position.x + 36)
				_apply_damage(10 + 3 * power, 3, false)

func lose_hp(amount: float) -> void:
	# Called by Earth's Twin Roots (Rootling.gd)
	_apply_damage(amount, 2, false, false)

func clear_effects() -> void:
	wind.remaining = 0
	position = rest_position
	burn_left = 0.0
	burn_tick = 0.0
	burn_damage = 0.0
	chilled = 0.0
	frozen = 0.0
	flash = 0.0
	wobble = 0.0
	popups.clear()
	art.rotation = 0.0
	art.modulate = Color.WHITE
	queue_redraw()

func _apply_damage(amount: float, element: int, is_burn: bool, big := false) -> void:
	if amount <= 0.0:
		return
	hp = 999999.0
	flash = 0.14 if not is_burn else 0.08
	if not is_burn:
		wobble = 1.0
		var player := get_tree().get_first_node_in_group("Player") as Node2D
		wobble_dir = 1.0 if (not player or global_position.x >= player.global_position.x) else -1.0
		AudioManager.cue(&"bone_hit", global_position, -16.0, 900.0, AudioManager.Layer.ACTION, 0.05)
	var col: Color = Color("#ffcf78") if is_burn else GameManager.COLORS[clampi(element, 0, GameManager.COLORS.size()-1)]
	var txt := str(int(amount)) if absf(amount - round(amount)) < 0.05 else ("%.1f" % amount)
	if big:
		txt += "!"
	popups.append({
		"text": txt,
		"pos": Vector2(randf_range(-16.0, 16.0), -88.0 + randf_range(-8.0, 6.0)),
		"vx": randf_range(-16.0, 16.0),
		"age": 0.0,
		"color": col,
		"size": 27 if big else (19 if is_burn else 23)
	})
	damaged.emit(amount, element, is_burn)
	queue_redraw()

func _draw() -> void:
	# Burning flame wisps on dummy
	if burn_left > 0.0:
		for i in range(4):
			var fx := sin(phase * 9.0 + i * 1.7) * 16.0
			var fy := -22.0 - fposmod(phase * 48.0 + i * 19.0, 66.0)
			draw_rect(Rect2(fx - 3.0, fy - 3.0, 6.0, 6.0), Color(1.0, 0.56, 0.24, 0.72))
	# Chilled frost ring at base
	if chilled > 0.0 and frozen <= 0.0:
		draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.30))
		draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 24, Color(0.58, 0.88, 0.98, 0.75), 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Ice Prison crystal cage
	if frozen > 0.0:
		var poly := PackedVector2Array([
			Vector2(-28, 0), Vector2(-34, -48), Vector2(-14, -98),
			Vector2(6, -104), Vector2(34, -64), Vector2(28, -4)
		])
		draw_colored_polygon(poly, Color(0.43, 0.82, 1.0, 0.34))
		poly.append(poly[0])
		draw_polyline(poly, Color("#c4eeff"), 3.0)
	# Floating damage numbers
	for pop in popups:
		var age: float = pop["age"]
		var alpha := clampf(1.0 - maxf(0.0, age - 0.45) / 0.40, 0.0, 1.0)
		var pos: Vector2 = pop["pos"]
		var col: Color = pop["color"]
		var sz: int = pop["size"]
		var text: String = pop["text"]
		var draw_pos := Vector2(pos.x - 30.0, pos.y)
		draw_string_outline(FONT, draw_pos, text, HORIZONTAL_ALIGNMENT_CENTER, 60, sz, 4, Color(0.05, 0.08, 0.12, alpha))
		draw_string(FONT, draw_pos, text, HORIZONTAL_ALIGNMENT_CENTER, 60, sz, Color(col.r, col.g, col.b, alpha))
