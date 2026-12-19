extends Area2D

const BURST_TIME := 0.36
const POTION_LIGHT := Color("#be70ff")
const RUNE_LIGHT := Color("#64ccff")
const GOLD := Color("#ffda88")
const PEARL := Color("#fff4ff")

@export var is_stone := false
var origin: Vector2
var elapsed := 0.0
var taken := false
var burst := 0.0
var light_color: Color

func _ready() -> void:
	origin = position
	elapsed = position.x * 0.012
	light_color = RUNE_LIGHT if is_stone else POTION_LIGHT
	if is_stone:
		$Sprite2D.texture = preload("res://Assets/Cistern/rune.png")
		$Sprite2D.scale = Vector2(1.75, 1.75)

func _process(delta: float) -> void:
	if taken:
		burst = minf(1.0, burst + delta / BURST_TIME)
		if burst >= 1.0:
			queue_free()
			return
	else:
		elapsed += delta
		position.y = origin.y + 4 * sin(elapsed * 2.6)
	if taken or get_viewport_rect().grow(48).has_point(get_global_transform_with_canvas().origin):
		queue_redraw()

func _draw() -> void:
	if taken:
		draw_burst()
		return
	var pulse := 0.8 + 0.2 * sin(elapsed * 3.4)
	var center := Vector2.ZERO if is_stone else Vector2(-1, 5)
	for i in 4:
		draw_circle(center, 27 - i * 4, Color(light_color, pulse * (0.05 + i * 0.03)))
	for i in 4:
		var t := fposmod(elapsed * 0.53 + i * 0.25, 1.0)
		var side := 1 if i % 2 == 0 else -1
		var pos := Vector2(side * (17 + 4 * sin(t * TAU + i)), 18 - t * 44)
		var tint := (PEARL if is_stone else GOLD) if i < 2 else light_color
		glint(pos, tint, sin(t * PI))

func glint(pos: Vector2, tint: Color, strength: float) -> void:
	var corner := pos.round() - Vector2.ONE
	var color := Color(tint, strength)
	draw_rect(Rect2(corner, Vector2(2, 2)), color)
	if strength < 0.64:
		return
	if is_stone:
		for dir in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			draw_rect(Rect2(corner + dir * 3, Vector2(2, 2)), color)
	else:
		draw_rect(Rect2(corner - Vector2(2, 0), Vector2(6, 2)), color)
		draw_rect(Rect2(corner - Vector2(0, 4), Vector2(2, 10)), color)
	draw_rect(Rect2(corner, Vector2(2, 2)), Color(PEARL, strength))

func draw_burst() -> void:
	var fade := 1.0 - burst
	var reach := 1.0 - fade * fade
	draw_circle(Vector2.ZERO, 13 + reach * 15, Color(light_color, 0.34 * fade * fade))
	for i in 8:
		var angle := i * TAU / 8.0
		var radius := 12 + reach * (32 if i % 2 == 0 else 21)
		if not is_stone:
			angle += 0.5 * reach
		var pos := Vector2.from_angle(angle) * radius
		pos.y -= (6 if is_stone else 22) * burst
		var tint := light_color if i % 2 == 0 else (PEARL if is_stone else GOLD)
		glint(pos, tint, minf(1.0, fade * 1.75))

func _on_body_entered(body: Node2D) -> void:
	if taken or GameManager.busy or GameManager.modal or GameManager.in_spirit or not body.is_in_group("Player"):
		return
	taken = true
	z_index = 4
	GameManager.collect(is_stone)
	AudioManager.cue(&"rune" if is_stone else &"coin_pickup",global_position,-11.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property($Sprite2D, "position:y", -24.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property($Sprite2D, "modulate:a", 0.0, 0.17).set_delay(0.05)
