extends CharacterBody2D


@export var move_speed := 400.0
@export var jump_force := 650.0
@export var gravity := 1800.0
@export var max_jump_count := 3
@export var double_jump := true
@export var jump_cut := 0.5

var jumps := 2
var step_distance := 0.0
var facing := 1
var immunity := 0.0
var cooldown := 0.0
var shield_flash := 0.0
var shield_phase := 0.0
var _had_shield_draw := false
var climbing := false
signal spirit_fell
const SPIRIT_SPEED := 1.35
var spirit_time := 0.0
var last_floor: Vector2
var spawn_position: Vector2
var in_market := false
var staff := Sprite2D.new()
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func _ready() -> void:
	spawn_position = position
	last_floor = position
	staff.centered = false
	staff.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	staff.show_behind_parent = true
	staff.offset = Vector2(-16, -38)
	sprite.add_child(staff)
	sprite.frame_changed.connect(sync_staff_pose)
	sprite.animation_changed.connect(sync_staff_pose)
	GameManager.changed.connect(update_staff)
	update_staff()

func update_staff() -> void:
	staff.visible = GameManager.element >= 0 and not GameManager.in_spirit
	if staff.visible:
		staff.texture = GameManager.staff_textures[GameManager.element]
		sync_staff_pose()

func sync_staff_pose() -> void:
	# Palm centres measured in the 80 x 114 Coco animation frames.
	var palm := Vector2(60, 85)
	var lean := 0.30
	match sprite.animation:
		&"Jump":
			palm = Vector2(70, 52)
			lean = 0.48
		&"Walk":
			palm = Vector2(63, 86) if sprite.frame == 0 else Vector2(59, 86)
			lean = 0.36 if sprite.frame == 0 else 0.26
	var grip := palm - Vector2(40, 57)
	var mirror := Vector2(facing, 1)
	staff.transform = Transform2D(Vector2.RIGHT.rotated(lean) * mirror,
		Vector2.DOWN.rotated(lean) * mirror, grip * mirror)

func _physics_process(delta: float) -> void:
	if GameManager.busy or GameManager.modal:
		sprite.pause()
		return
	immunity = maxf(0.0, immunity - delta)
	if GameManager.in_spirit:
		spirit_time += delta
		modulate = Color(1.65, 1.65, 1.65, 0.66)
		sprite.position.y = -52 + roundf(sin(spirit_time * 4) * 3)
		queue_redraw()
	else:
		modulate.a = 0.45 if immunity > 0 and int(immunity * 10) % 2 == 0 else 1.0
	cooldown -= delta
	var axis := clampf(Input.get_axis("Left", "Right") + Input.get_axis("ui_left", "ui_right"), -1.0, 1.0)
	var vertical := clampf(Input.get_axis("ClimbUp", "ClimbDown") + Input.get_axis("ui_up", "ui_down"), -1.0, 1.0)
	var vine := nearby_vine()
	if vine == null:
		climbing = false
	elif vertical != 0:
		climbing = true
	if is_on_floor() or climbing:
		jumps = max_jump_count if double_jump else 1
	var speed_factor := 1.0 + GameManager.adventure.bonus("speed")
	if GameManager.in_spirit:
		speed_factor = SPIRIT_SPEED + (0.2 if GameManager.adventure.state.talents[2] >= 2 else 0.0)
	velocity.x = axis * move_speed * speed_factor
	if climbing:
		velocity.y = vertical * 235.0 * speed_factor
	else:
		velocity.y += gravity * delta
	if Input.is_action_just_pressed("Jump") and jumps > 0:
		climbing = false
		velocity.y = -jump_force
		jumps -= 1
		AudioManager.local(&"jump",-14.0)
	if Input.is_action_just_released("Jump") and velocity.y < 0 and not climbing:
		velocity.y *= jump_cut
	set_collision_mask_value(2, not climbing)
	var grounded := is_on_floor()
	var fall_speed := velocity.y
	var old_x := position.x
	move_and_slide()
	if is_on_floor() and not GameManager.in_spirit and position.y < 560:
		last_floor = position
	if is_on_floor() and not grounded and fall_speed>285:
		AudioManager.cue(&"land",global_position,-19.0)
		step_distance = 0
	elif is_on_floor() and grounded:
		step_distance += absf(position.x-old_x)
		if step_distance>=151:
			step_distance = 0
			AudioManager.cue(&"step",global_position,-26.0,260,AudioManager.Layer.DETAIL,0.33)
	position.x = clampf(position.x, get_tree().current_scene.get_meta("world_left", 0) + 26, get_tree().current_scene.get_meta("world_width", 6000) - 26)
	if position.y > 720:
		take_hit(true)
	if absf(axis) > 0.01:
		facing = 1 if axis > 0 else -1
	sprite.flip_h = facing < 0
	sprite.play("Walk" if (is_on_floor() and axis != 0) or (climbing and vertical != 0) else ("Idle" if is_on_floor() or climbing else "Jump"))
	$ParticleTrails.emitting = is_on_floor() and axis != 0
	sync_staff_pose()
	if GameManager.in_spirit or in_market:
		return
	if staff.visible and Input.is_action_pressed("Cast") and cooldown <= 0:
		AudioManager.local(AudioManager.CAST[GameManager.element],-13.0)
		cooldown = 0.44
		var bolt = preload("res://Scripts/Spell.gd").new()
		get_parent().add_child(bolt)
		bolt.launch(staff.to_global(Vector2(0, -29)), Vector2(facing, 0), false)
		Badges.record_shot(GameManager.element)

	if Input.is_action_just_pressed("Ability"):
		cast_skill()

	if InputMap.has_action("Shield") and Input.is_action_just_pressed("Shield"):
		if GameManager.begin_shield():
			AudioManager.local(&"shield")
			shield_flash = 0.30
			shield_phase = 0.0
	shield_flash = maxf(0.0, shield_flash - delta)
	var draw_shield := GameManager.shield_active > 0.0 or shield_flash > 0.0
	if draw_shield:
		shield_phase += delta
		queue_redraw()
		_had_shield_draw = true
	elif _had_shield_draw:
		_had_shield_draw = false
		queue_redraw()

func cast_skill() -> void:
	if not GameManager.begin_skill():
		return
	AudioManager.local(AudioManager.ACTIVE[GameManager.element],-8.0,AudioManager.Layer.FOCUS)
	if GameManager.element == 2:
		for side in [-1,1]:
			var rootling = preload("res://Scripts/Rootling.gd").new()
			rootling.side = side
			get_parent().add_child(rootling)
			rootling.global_position = global_position + Vector2(side*31,0)
	else:
		var bolt = preload("res://Scripts/Spell.gd").new()
		bolt.special = true
		get_parent().add_child(bolt)
		bolt.launch(staff.to_global(Vector2(0, -29)),Vector2(facing,0),false)

func nearby_vine() -> Node2D:
	for vine in get_tree().get_nodes_in_group("climbable"):
		if absf(global_position.x - vine.global_position.x) < 40:
			var offset_y: float = global_position.y - 30 - vine.global_position.y
			if offset_y >= -40 and offset_y <= vine.length + 32:
				return vine
	return null

# A fatal jump may end over a gap. Anchor the body on the platform below or the last ledge.
func resting_place() -> Vector2:
	if position.y < 560:
		var ray := PhysicsRayQueryParameters2D.create(position + Vector2.UP * 4, Vector2(position.x, 560), 3)
		ray.exclude = [get_rid()]
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty() and not hit.collider.is_in_group("Traps"):
			return hit.position + Vector2.UP
	return last_floor

func take_hit(respawn := false) -> void:
	if GameManager.busy or GameManager.modal or (immunity > 0 and not respawn):
		return
	if GameManager.in_spirit:
		if respawn:
			spirit_fell.emit()
		return
	if GameManager.training_mode or GameManager.invincible:
		# A pit still needs to return Coco to solid ground.
		if respawn:
			position = spawn_position
			velocity = Vector2.ZERO
			jumps = max_jump_count
			climbing = false
		return
	if GameManager.shield_active > 0.0 and position.y <= 720.0:
		AudioManager.cue(&"block",global_position,-14,600,AudioManager.Layer.ACTION,0.55)
		shield_flash = 0.28
		if respawn:
			velocity.y = -280.0
		queue_redraw()
		return
	AudioManager.local(&"hurt",-8.0,AudioManager.Layer.FOCUS)
	Badges.lost_heart = true
	GameManager.lives -= 1
	GameManager.changed.emit()
	if GameManager.lives <= 0:
		GameManager.busy = true
		get_tree().call_group("chapter_ui", "show_defeat")
		return
	immunity = 1.45 + GameManager.adventure.bonus("grace")
	if respawn:
		AudioManager.cue(&"respawn",spawn_position,-14,5000)
		position = spawn_position
		velocity = Vector2.ZERO
		jumps = max_jump_count
		climbing = false
	else:
		velocity.y = -240
	GameManager.notice.emit(GameManager.tx("Kalan can  %d / %d", "Lives left  %d / %d") % [GameManager.lives, GameManager.max_lives])

func _draw() -> void:
	if GameManager.in_spirit:
		for i in 12:
			var rise := fposmod(spirit_time * 0.82 + i * 0.41, 1.0)
			var x := 31 * sin(i * 2.1 + rise) - velocity.x * 0.12 * rise
			draw_rect(Rect2(roundf(x), -4 - floorf(95 * rise), 2, 4), Color(Color.WHITE, sin(PI * rise)))
		return
	var active := GameManager.shield_active
	if active <= 0.0 and shield_flash <= 0.0:
		return
	var center := Vector2(0.0, -40.0)
	var flash_k := clampf(shield_flash / 0.30, 0.0, 1.0)
	if active > 0.0:
		var warn := (0.45 + 0.55 * absf(sin(shield_phase * 22.0))) if active < 0.55 else 1.0
		var pulse := 0.5 + 0.5 * sin(shield_phase * 6.5)
		var r := 46.0 + pulse * 2.5
		draw_circle(center, r, Color(0.54, 0.84, 0.76, (0.14 + 0.22 * flash_k) * warn))
		draw_arc(center, r, 0.0, TAU, 32, Color(0.89, 0.72, 0.47, (0.88 + 0.12 * flash_k) * warn), 2.5)
		draw_arc(center, r - 4.0, 0.0, TAU, 28, Color(0.65, 0.88, 0.78, 0.65 * warn), 1.5)
		for i in range(6):
			var ang := shield_phase * 2.0 + i * (TAU / 6.0)
			var pt := center + Vector2(cos(ang), sin(ang)) * r
			var d := PackedVector2Array([pt + Vector2(0, -3.5), pt + Vector2(3.5, 0), pt + Vector2(0, 3.5), pt + Vector2(-3.5, 0)])
			draw_colored_polygon(d, Color(0.96, 0.90, 0.72, 0.9 * warn))
	if flash_k > 0.0:
		var ring_r := 46.0 + (1.0 - flash_k) * 18.0
		draw_arc(center, ring_r, 0.0, TAU, 28, Color(0.95, 0.98, 0.88, flash_k * 0.9), 3.0)

func _on_collision_body_entered(body: Node2D) -> void:
	if body.is_in_group("Traps"):
		take_hit(true)
