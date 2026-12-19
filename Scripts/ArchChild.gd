extends "res://Scripts/StoryProp.gd"

var art := Sprite2D.new()
var walking_home := false
var step_time := 0.0

func _ready() -> void:
	z_index = 2
	prepare_prompt(GameManager.tx("[E] Konuş", "[E] Talk"), -82)
	if marker.seen:
		queue_free()
		return
	art.texture = preload("res://Assets/Cistern/arch_child.png")
	art.hframes = 5
	art.scale = Vector2(2, 2)
	art.position.y = -31
	add_child(art)

func leave_for_home() -> void:
	walking_home = true
	hint.hide()
	art.flip_h = false

func _process(delta: float) -> void:
	if not walking_home or GameManager.modal or GameManager.busy:
		return
	position.x -= 88.0 * delta
	step_time += delta
	art.frame = 1 + floori(step_time * 8.0) % 4
	if position.x < -24:
		queue_free()
