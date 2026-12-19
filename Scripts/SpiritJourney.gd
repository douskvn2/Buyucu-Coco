extends Node2D

const FIRST_STAGE := 7
const REACH := 82.0
const ENEMY := preload("res://Scripts/Enemy.gd")
const SPELL := preload("res://Scripts/Spell.gd")
const ROOTLING := preload("res://Scripts/Rootling.gd")
const UI := preload("res://Scripts/CisternUI.gd")

# Keep the actual battlefield out of the scene tree while travelling through the echoes.
var battlefield: Node2D
var bosses: Array[Node2D] = []
var destination: Vector2
var course: Node2D
var body: Sprite2D
var ui := UI.new()
var location: Label
var objective: Label
var filter := ShaderMaterial.new()
var returning := false
var vault := -1

func begin(stage: Node2D) -> void:
	var tree := stage.get_tree()
	battlefield = stage
	destination = stage.player.resting_place()
	vault = stage.areas.active
	for actor in stage.get_children():
		if actor is SPELL or actor is ROOTLING:
			actor.queue_free()
		elif actor is ENEMY and actor.hp > 0:
			actor.aiming = false
			actor.shot_timer = maxf(actor.shot_timer, 0.7)
			actor.pillars.clear()
			actor.burn_left = 0
			if actor.boss:
				bosses.append(actor)
	GameManager.in_spirit = true
	GameManager.shield_active = 0
	tree.root.remove_child(stage)
	tree.root.add_child(self)
	tree.current_scene = self
	build_overlay()
	enter_course(FIRST_STAGE)

func build_overlay() -> void:
	ui.layer = 10
	add_child(ui)
	var strip := ui.plate(ui, Vector2(16, 12), Vector2(928, 50))
	location = ui.caption(strip, "", Vector2(16, 11), 24)
	objective = ui.caption(strip, "", Vector2(365, 12), 22, ui.MINT)
	objective.size.x = 542
	objective.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var effect := CanvasLayer.new()
	effect.layer = 110
	add_child(effect)
	var screen := ColorRect.new()
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	filter.shader = preload("res://Assets/Cistern/spirit.gdshader")
	screen.material = filter

func enter_course(number: int) -> void:
	if course:
		remove_child(course)
		course.queue_free()
		body = null
	course = load(GameManager.scene_path(number)).instantiate()
	# Keep the original terrain, climbing routes, scenery and door geometry.
	for path in ["HUD", "Pickups", "Forge"]:
		var unused := course.get_node_or_null(path)
		if unused:
			unused.free()
	if number == GameManager.level:
		for actor in course.get_children():
			if actor is ENEMY:
				var live := battlefield.get_node_or_null(NodePath(actor.name))
				if live:
					actor.position = live.position
				else:
					actor.free()
	set_meta("world_left", 0)
	set_meta("world_width", course.width)
	add_child(course)
	course.player.spirit_fell.connect(fall)
	course.get_node("Player/Camera2D").make_current()
	course.get_node("Player/Camera2D").reset_smoothing()
	location.text = GameManager.tx("RUH    %02d  %s", "SPIRIT    %02d  %s") % [number, GameManager.stage_title(number - 1)]
	if number == GameManager.level:
		course.get_node("LevelFinishDoor").modulate.a = 0.35
		if vault >= 0:
			objective.text = GameManager.tx("E ile zindana gir   >   ","Enter the dungeon with E   >   ") + GameManager.adventure.title(GameManager.adventure.NAMES[vault])
		else:
			place_body()
	else:
		objective.text = GameManager.tx("Geçide ulaş   >   Bedenin %d. bölümde", "Reach the gate   >   Body in stage %d") % GameManager.level
	GameManager.busy = false

func place_body() -> void:
	body = Sprite2D.new()
	body.texture = battlefield.player.sprite.sprite_frames.get_frame_texture(&"Idle", 0)
	body.texture_filter = TEXTURE_FILTER_NEAREST
	body.flip_h = battlefield.player.facing < 0
	body.z_index = 4
	body.position = destination + Vector2(0, -24)
	body.rotation = -PI * 0.5
	course.add_child(body)
	var marker := preload("res://Scripts/UnreadMarker.gd").new()
	marker.name = "BodyMarker"
	body.add_child(marker)
	marker.global_rotation = 0
	marker.global_position = destination + Vector2(0, -87)

func fall() -> void:
	if GameManager.busy or returning:
		return
	GameManager.busy = true
	enter_course.call_deferred(FIRST_STAGE)

func _physics_process(delta: float) -> void:
	if GameManager.busy or returning:
		return
	for boss in bosses:
		boss.recover_health(delta)
	var player: CharacterBody2D = course.player
	if body:
		var distance := player.position.distance_to(destination)
		if distance < REACH:
			objective.text = GameManager.tx("[E] Bedenine dön   /   1 can", "[E] Reclaim body   /   1 heart")
			if Input.is_action_just_pressed("Interact"):
				reunite()
		else:
			var offset := destination - player.position
			var arrow := ">" if offset.x >= 0 else "<"
			if absf(offset.x) < 58:
				arrow = "^" if offset.y < 0 else "v"
			objective.text = GameManager.tx("Bedenini bul  ", "Find your body  ") + arrow
	elif course.number == GameManager.level and vault >= 0:
		if course.areas.interact(Input.is_action_just_pressed("Interact")) and course.areas.active == vault:
			place_body()
	elif course.get_node("LevelFinishDoor").overlaps_body(player):
		GameManager.busy = true
		enter_course.call_deferred(course.number + 1)

func reunite() -> void:
	returning = true
	GameManager.busy = true
	body.get_node("BodyMarker").hide()
	objective.hide()
	AudioManager.local(&"respawn", -9)
	var soul: CharacterBody2D = course.player
	var tween := create_tween().set_parallel(true)
	tween.tween_property(soul, "position", destination, 0.26)
	tween.tween_property(soul, "modulate:a", 0.0, 0.32)
	tween.tween_property(body, "rotation", 0.0, 0.45).set_delay(0.16).set_trans(Tween.TRANS_SINE)
	tween.tween_property(body, "position", destination + Vector2(0, -48), 0.45).set_delay(0.16)
	tween.tween_method(set_greyscale, 1.0, 0.0, 0.61)
	tween.chain().tween_callback(restore_battlefield)

func set_greyscale(amount: float) -> void:
	filter.set_shader_parameter("amount", amount)

func restore_battlefield() -> void:
	var tree := get_tree()
	var stage := battlefield
	battlefield = null
	tree.root.remove_child(self)
	queue_free()
	GameManager.in_spirit = false
	GameManager.lives = 1
	var player: CharacterBody2D = stage.player
	player.position = destination
	player.velocity = Vector2.ZERO
	player.climbing = false
	player.jumps = player.max_jump_count
	player.immunity = 3.1 if GameManager.adventure.state.talents[2] == 3 else 1.1
	player.sprite.play("Idle")
	tree.root.add_child(stage)
	tree.current_scene = stage
	player.get_node("Camera2D").make_current()
	player.get_node("Camera2D").reset_smoothing()
	GameManager.busy = false
	GameManager.changed.emit()

func _exit_tree() -> void:
	# Abandoning the journey from the pause menu also releases the suspended battle.
	if is_instance_valid(battlefield):
		battlefield.free()
		battlefield = null
