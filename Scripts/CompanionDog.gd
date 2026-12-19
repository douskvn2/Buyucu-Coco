extends Node2D

const FRAMES := [preload("res://Assets/Cistern/dog0.png"), preload("res://Assets/Cistern/dog1.png")]
const COMBAT_SPEED := 340.0
const FOLLOW_SPEED := 380.0
const CATCHUP_SPEED := 520.0
const ATTACK_DAMAGE := 18.0
const ATTACK_COOLDOWN := 0.95

var hit_height := 22.0
var hit_radius := 22.0
var max_hits := GameManager.DOG_MAX_HITS
var hits_left := GameManager.DOG_MAX_HITS
var respawn_timer := 0.0
var hit_immunity := 0.0
var flash := 0.0
var attack_cd := 0.0
var bite_flash := 0.0
var bite_target := Vector2.ZERO
var spawn_flash := 0.75
var death_flash := 0.0
var leaping := false
var facing := 1
var phase := 0.0
var moving := false
var art := Sprite2D.new()

func _ready() -> void:
	add_to_group("allies")
	max_hits = GameManager.DOG_MAX_HITS
	hits_left = clampi(GameManager.dog_hp, 1, max_hits)
	respawn_timer = GameManager.dog_respawn
	if respawn_timer > 0.0:
		hits_left = 0
		remove_from_group("allies")
		art.visible = false
	art.texture = FRAMES[0]
	art.scale = Vector2(1.55, 1.55)
	art.position.y = -art.texture.get_height() * art.scale.y / 2.0
	add_child(art)
	z_index = 4

func _physics_process(delta: float) -> void:
	if GameManager.modal or GameManager.busy:
		return
	var player := get_tree().get_first_node_in_group("Player") as CharacterBody2D
	if not player:
		return
	phase += delta
	spawn_flash = maxf(0.0, spawn_flash - delta)
	death_flash = maxf(0.0, death_flash - delta)
	if respawn_timer > 0.0:
		respawn_timer = maxf(0.0, respawn_timer - delta)
		GameManager.dog_respawn = respawn_timer
		GameManager.dog_hp = 0
		if respawn_timer <= 0.0:
			respawn_beside(player)
		queue_redraw()
		return
	hit_immunity = maxf(0.0, hit_immunity - delta)
	flash = maxf(0.0, flash - delta)
	attack_cd = maxf(0.0, attack_cd - delta)
	bite_flash = maxf(0.0, bite_flash - delta)

	var target := find_target(player)
	var dist_to_player := global_position.distance_to(player.global_position)
	if (target == null and dist_to_player > 520.0) or dist_to_player > 880.0:
		warp_to(player)
		target = find_target(player)

	var goal: Vector2
	var speed := FOLLOW_SPEED
	if target:
		var is_boss := bool(target.get("boss"))
		var standoff := 64.0 if is_boss else 42.0
		var side := -standoff if global_position.x <= target.global_position.x else standoff
		goal = target.global_position + Vector2(side, 0.0)
		speed = COMBAT_SPEED
	else:
		var pf: int = int(player.get("facing"))
		if pf == 0:
			pf = 1
		goal = player.global_position + Vector2(-pf * 46.0, 0.0)
		speed = CATCHUP_SPEED if dist_to_player > 240.0 else FOLLOW_SPEED

	# Always move smoothly toward goal.x — never gets stuck on pits, ledges, or spike gaps
	var dx := goal.x - global_position.x
	moving = absf(dx) > 4.0
	if moving:
		facing = 1 if dx > 0.0 else -1
	var next_x := move_toward(global_position.x, goal.x, speed * delta)
	position.x = next_x

	# Always probe using goal.y so the dog smoothly climbs up OR drops down to match Coco / target
	var ground_y := probe_ground(position.x, goal.y, player)
	if ground_y > -9000.0:
		leaping = absf(position.y - ground_y) > 22.0
		position.y = move_toward(position.y, ground_y, 720.0 * delta)
	else:
		# Crossing a gap or spike chasm: leap smoothly through the air at Coco/target height
		leaping = true
		var air_y := goal.y - 20.0
		position.y = move_toward(position.y, air_y, 520.0 * delta)

	# Relentless melee attack whenever in range of target (skeletons first, then Boss)
	if target:
		facing = 1 if target.global_position.x >= global_position.x else -1
		var x_dist := absf(global_position.x - target.global_position.x)
		var y_dist := absf(global_position.y - target.global_position.y)
		var reach_x := 98.0 if bool(target.get("boss")) else 76.0
		if x_dist <= reach_x and y_dist <= 92.0:
			if attack_cd <= 0.0 and float(target.get("enrage_timer")) <= 0.0:
				attack_cd = ATTACK_COOLDOWN
				bite_flash = 0.26
				var th := float(target.get("hit_height"))
				bite_target = to_local(target.global_position - Vector2(0.0, th * 0.65))
				AudioManager.cue(&"bite",global_position,-19)
				target.lose_hp(ATTACK_DAMAGE, Color("#e8d9a8"), false, false, false)

	art.texture = FRAMES[0] if leaping else (FRAMES[int(phase * 10.0) % 2] if moving else FRAMES[0])
	art.flip_h = facing < 0
	var lunge_x := (facing * 16.0 * (bite_flash / 0.26)) if bite_flash > 0.0 else 0.0
	var bob_y := (-6.0 if leaping else ((-3.5 * absf(sin(phase * 12.0))) if moving else (sin(phase * 3.5) * 1.0)))
	art.position = Vector2(lunge_x, -art.texture.get_height() * art.scale.y / 2.0 + bob_y)
	if flash > 0.0:
		art.modulate = Color("#ffd7b1")
	elif hit_immunity > 0.0 and int(hit_immunity * 14.0) % 2 == 0:
		art.modulate = Color(1.0, 1.0, 1.0, 0.55)
	else:
		art.modulate = Color.WHITE
	GameManager.dog_hp = hits_left
	GameManager.dog_respawn = 0.0
	queue_redraw()

func find_target(player: CharacterBody2D) -> Node2D:
	# Priority 1: Non-boss skeleton archers -> Priority 2: Other non-boss skeletons -> Priority 3: Boss
	var best_archer: Node2D
	var best_archer_dist := INF
	var best_minion: Node2D
	var best_minion_dist := INF
	var best_boss: Node2D
	var best_boss_dist := INF
	for foe in get_tree().get_nodes_in_group("foes"):
		if not is_instance_valid(foe):
			continue
		if float(foe.get("hp")) <= 0.0:
			continue
		var pdist := player.global_position.distance_to(foe.global_position)
		var is_boss := bool(foe.get("boss"))
		var max_range := 860.0 if is_boss else 780.0
		if pdist > max_range:
			continue
		var ddist := global_position.distance_to(foe.global_position)
		if is_boss:
			if ddist < best_boss_dist:
				best_boss_dist = ddist
				best_boss = foe
		elif bool(foe.get("archer")):
			if ddist < best_archer_dist:
				best_archer_dist = ddist
				best_archer = foe
		else:
			if ddist < best_minion_dist:
				best_minion_dist = ddist
				best_minion = foe
	if best_archer:
		return best_archer
	if best_minion:
		return best_minion
	return best_boss

func probe_ground(x_pos: float, ref_y: float, player: CharacterBody2D) -> float:
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x_pos, ref_y - 44.0), Vector2(x_pos, ref_y + 140.0), 3)
	ray.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var col: Object = hit["collider"]
		if col is Node and (col as Node).is_in_group("Traps"):
			return -9999.0
		var hp_pos: Vector2 = hit["position"]
		return hp_pos.y
	return -9999.0

func warp_to(player: CharacterBody2D) -> void:
	var pf: int = int(player.get("facing"))
	if pf == 0:
		pf = 1
	var target_x := player.global_position.x - pf * 42.0
	var gy := probe_ground(target_x, player.global_position.y, player)
	if gy > -9000.0:
		global_position = Vector2(target_x, gy)
	else:
		global_position = player.global_position
	spawn_flash = 0.45

func respawn_beside(player: CharacterBody2D) -> void:
	hits_left = max_hits
	hit_immunity = 0.8
	attack_cd = 0.25
	GameManager.dog_hp = hits_left
	GameManager.dog_respawn = 0.0
	add_to_group("allies")
	art.visible = true
	warp_to(player)
	AudioManager.cue(&"respawn",global_position,-16)
	spawn_flash = 0.8
	GameManager.notice.emit("Sarnıç tazısı yeniden doğdu!")

func take_hit() -> void:
	if hits_left <= 0 or hit_immunity > 0.0 or respawn_timer > 0.0:
		return
	hits_left = maxi(0, hits_left - 1)
	hit_immunity = 0.65
	flash = 0.16
	GameManager.dog_hp = hits_left
	if hits_left <= 0:
		remove_from_group("allies")
		respawn_timer = GameManager.DOG_RESPAWN
		GameManager.dog_respawn = respawn_timer
		death_flash = 0.45
		art.visible = false
		GameManager.notice.emit("Sarnıç tazısı düştü! 9 sn sonra yeniden doğacak.")
	queue_redraw()

func _draw() -> void:
	if spawn_flash > 0.0:
		var t := spawn_flash / 0.8
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, 28.0 * (1.2 - 0.3 * t), Color(0.65, 0.88, 0.74, 0.32 * t))
		draw_arc(Vector2.ZERO, 32.0 * (1.25 - 0.3 * t), 0.0, TAU, 24, Color(Color("#e3b878"), 0.85 * t), 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if death_flash > 0.0:
		var dt := death_flash / 0.45
		draw_arc(Vector2(0, -hit_height), 36.0 * (1.2 - dt * 0.6), 0.0, TAU, 20, Color(Color("#a6d1b9"), 0.75 * dt), 2.5)
	if respawn_timer > 0.0:
		return
	if leaping:
		draw_line(Vector2(-facing * 26.0, -18.0), Vector2(-facing * 8.0, -18.0), Color(Color("#a6d1b9"), 0.45), 2.5)
		draw_line(Vector2(-facing * 22.0, -10.0), Vector2(-facing * 6.0, -10.0), Color(Color("#e3b878"), 0.40), 2.0)
	if bite_flash > 0.0:
		var bt := bite_flash / 0.26
		var start_ang := (-1.0 if facing > 0 else PI - 1.0)
		draw_arc(bite_target, 22.0 + (1.0 - bt) * 10.0, start_ang, start_ang + 2.0, 14, Color(Color("#fff3cf"), 0.95 * bt), 4.0)
		draw_arc(bite_target, 14.0 + (1.0 - bt) * 8.0, start_ang + 0.15, start_ang + 1.85, 12, Color(Color("#a6d1b9"), 0.90 * bt), 2.5)
		draw_line(Vector2(facing * 12.0, -24.0), bite_target, Color(Color("#e3b878"), 0.75 * bt), 2.5)
	if hits_left < max_hits:
		var w := 36.0
		var y := -46.0
		draw_rect(Rect2(-w / 2.0, y, w, 5.0), Color("#101e28"))
		var bar_col := Color("#8ee0a8") if hits_left == max_hits else (Color("#e3b878") if hits_left > 1 else Color("#e67c73"))
		draw_rect(Rect2(-w / 2.0 + 1.0, y + 1.0, (w - 2.0) * float(hits_left) / float(max_hits), 3.0), bar_col)
