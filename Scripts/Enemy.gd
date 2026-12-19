extends Node2D

@export var boss := false
@export var archer := false
@export var sovereign := false
@export var patrol := 100.0
var home: Vector2
var direction := -1
var vault := -1
var hp := 24.0
var max_hp := 24.0
const RECOVERY_DELAY := 8.0
const RECOVERY_PER_SECOND := 0.025
var time_unhurt := 0.0
var hit_height := 40.0
var hit_radius := 38.0
var shot_timer := 2.0
var burn_left := 0.0
var burn_tick := 0.0
var burn_damage := 0.0
var chilled := 0.0
var chill_slow := 0.80
var chill_bolt_mult := 0.80
var wind := preload("res://Scripts/WindLift.gd").new()
var frozen := 0.0
var flash := 0.0
var phase := 0.0
var engaged := false
var aiming := false
var aim_direction := Vector2.LEFT
var art := Sprite2D.new()
const BONES := [preload("res://Assets/Cistern/warden0.png"),preload("res://Assets/Cistern/warden1.png")]
const BOWS := [preload("res://Assets/Cistern/archer0.png"),preload("res://Assets/Cistern/archer1.png")]
const DAMAGE_POPUP := preload("res://Scripts/DamagePopup.gd")

# Final boss (sovereign) two-phase & summon state
const SOVEREIGN_PHASE1_HP := 420.0
const SOVEREIGN_PHASE2_HP := 480.0
const SOVEREIGN_PHASE1_BOLT_SPEED := 360.0
const SOVEREIGN_PHASE2_BOLT_SPEED := 440.0
const ENRAGE_DURATION := 1.35
const RISE_DURATION := 0.85

const STORY_BOSSES := preload("res://Assets/Cistern/story_bosses.png")
const GUARDIAN_WALK := preload("res://Assets/Cistern/guardian_walk.png")
# Distance covered per cycle, from the dragging roots to the lighter plague doctor.
const STRIDE_PX := [68.0, 60.0, 64.0, 49.0]
var walk_frames: Array[AtlasTexture] = []
var cast_frames: Array[AtlasTexture] = []
var cast_release := 0.0
var stride := 0.0
var walk_phase := 1.0
var foot_distance := 0.0
var blink_warned := false
var summoned := false
var rise_timer := 0.0
var boss_stage := 1
var boss_awake := false
var enrage_timer := 0.0
var summon_timer := 0.0
var pillar_timer := 0.0
var teleport_timer := 0.0
var blink_flash := 0.0
var blink_from := Vector2.ZERO
var pillars: Array[Dictionary] = []
var summoned_archers: Array = []
var aura_sparks: Array[Dictionary] = []

func animation_row(sheet: Texture2D, row: int) -> Array[AtlasTexture]:
	var frames: Array[AtlasTexture] = []
	var width := sheet.get_width() >> 2
	for column in 4:
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(column * width, row * 64, width, 64)
		frame.filter_clip = true
		frames.append(frame)
	return frames

func animate_boss(travel: float) -> void:
	if not cast_frames.is_empty():
		if aiming:
			art.texture = cast_frames[2 if shot_timer <= aim_duration() * 0.55 else 1]
			return
		if cast_release > 0.0:
			art.texture = cast_frames[3]
			return
	if is_zero_approx(travel):
		walk_phase = 1.0
		art.texture = walk_frames[1] if cast_frames.is_empty() else cast_frames[0]
		return
	# Backpedal when moving away but still facing Coco.
	var forward := -travel if art.flip_h else travel
	walk_phase = fposmod(walk_phase + forward * walk_frames.size() / stride, walk_frames.size())
	art.texture = walk_frames[floori(walk_phase)]

func _ready() -> void:
	add_to_group("foes")
	home = position
	if boss:
		max_hp = SOVEREIGN_PHASE1_HP if sovereign else 135.0
		hit_height = 66 if sovereign else 56
		hit_radius = 53 if sovereign else 49
	elif archer:
		max_hp = 28.0 if summoned else 32.0
	hp = max_hp
	art.scale = Vector2.ONE * 1.85
	if boss and vault < 0:
		var row := 2 if sovereign else 0
		walk_frames = animation_row(STORY_BOSSES, row)
		cast_frames = animation_row(STORY_BOSSES, row + 1)
		stride = 78.0 if sovereign else 56.0
		art.texture = cast_frames[0]
		# Keep the original heights of the two encounters, with boots on the floor.
		art.scale = Vector2.ONE * (2.4 if sovereign else 1.75)
	elif vault >= 0:
		walk_frames = animation_row(GUARDIAN_WALK, vault)
		stride = STRIDE_PX[vault]
		art.texture = walk_frames[1]
		max_hp = [90.0,110.0,165.0,220.0][vault]
		hp = max_hp
		var nameplate := Label.new()
		nameplate.text = GameManager.adventure.title(GameManager.adventure.GUARDIANS[vault])
		nameplate.add_theme_font_override("font",preload("res://Assets/Fonts/VT323-Regular.ttf"))
		nameplate.add_theme_font_size_override("font_size",20)
		nameplate.add_theme_constant_override("outline_size",4)
		nameplate.position = Vector2(-120,-157)
		nameplate.size.x = 240
		nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(nameplate)
	else:
		art.texture = BOWS[0] if archer else BONES[0]
	if summoned and rise_timer > 0.0:
		art.scale.y = 0.1
		shot_timer = 1.65
	else:
		shot_timer += fmod(home.x*0.009,0.7)
	art.position.y = -art.texture.get_height()*art.scale.y/2.0
	add_child(art)
	z_index = 2

func recover_health(delta: float) -> void:
	if vault == 0 or not boss or hp <= 0 or hp >= max_hp:
		return
	time_unhurt += delta
	if time_unhurt > RECOVERY_DELAY:
		hp = minf(max_hp, hp + max_hp * RECOVERY_PER_SECOND * minf(delta, time_unhurt - RECOVERY_DELAY))
		if is_inside_tree():
			queue_redraw()

func _physics_process(delta: float) -> void:
	if GameManager.modal or GameManager.busy or GameManager.in_spirit or hp <= 0:
		return
	recover_health(delta)
	var player := get_tree().get_first_node_in_group("Player") as CharacterBody2D
	if not player:
		return
	if rise_timer > 0.0:
		phase += delta
		rise_timer = maxf(0.0, rise_timer - delta)
		var progress := clampf(1.0 - rise_timer / RISE_DURATION, 0.05, 1.0)
		art.scale = Vector2(1.85, 1.85 * progress)
		art.position.y = -art.texture.get_height() * art.scale.y / 2.0
		art.flip_h = player.position.x < position.x
		art.modulate = Color("#c88cff").lerp(Color.WHITE, progress)
		queue_redraw()
		return
	if boss and sovereign:
		blink_flash = maxf(0.0, blink_flash - delta)
		update_pillars(delta, player)
		if enrage_timer > 0.0:
			phase += delta
			enrage_timer = maxf(0.0, enrage_timer - delta)
			update_aura_sparks(delta, true)
			art.texture = cast_frames[2 if enrage_timer > 0.22 else 0]
			art.position.x = sin(phase * 52.0) * 5.0
			art.position.y = -art.texture.get_height() * art.scale.y / 2.0 - 12.0 * sin((1.0 - enrage_timer / ENRAGE_DURATION) * PI)
			art.modulate = Color("#ff477e").lerp(Color("#f4c2ff"), 0.5 + 0.5 * sin(phase * 24.0))
			if enrage_timer <= 0.0:
				art.position.x = 0.0
			queue_redraw()
			return
		if boss_stage == 2:
			update_aura_sparks(delta, false)
	if burn_left > 0:
		burn_tick -= minf(delta,burn_left)
		burn_left = maxf(0,burn_left-delta)
		while burn_tick <= 0.0001:
			burn_tick += 0.5
			lose_hp(burn_damage, Color("#ffcf78"), false, true)
			if hp <= 0 or enrage_timer > 0.0:
				return
	if wind.advance(self, delta):
		queue_redraw()
		return
	if frozen > 0:
		frozen = maxf(0,frozen-delta)
		art.modulate = Color("#83c8f3")
		queue_redraw()
		return
	phase += delta
	chilled = maxf(0,chilled-delta)
	flash = maxf(0,flash-delta)
	var slow := chill_slow if chilled > 0.0 else 1.0
	var distance := global_position.distance_to(player.global_position)
	if boss and sovereign:
		if distance < 640.0 and not boss_awake:
			AudioManager.cue(&"valmor_awake",global_position,-8,1200)
			boss_awake = true
		engaged = boss_awake and distance < 920.0
	else:
		engaged = distance < (620 if boss else 480)
	var move_spd := 82.0
	var patrol_span := patrol
	if boss:
		if sovereign:
			move_spd = 142.0 if boss_stage == 2 else 108.0
			patrol_span = patrol + 75.0 if boss_stage == 2 else patrol
		else:
			move_spd = 87.0
	elif archer:
		move_spd = 41.0
	var previous_x := position.x
	if (not boss or engaged) and not aiming:
		position.x += direction*delta*move_spd*slow
		position.x = clampf(position.x,home.x-patrol_span,home.x+patrol_span)
		if not boss:
			foot_distance += absf(position.x-previous_x)
			if foot_distance>=70:
				foot_distance = 0
				AudioManager.cue(&"bone_step",global_position,-20,320,AudioManager.Layer.DETAIL,0.62)
		if position.x <= home.x-patrol_span: direction = 1
		if position.x >= home.x+patrol_span: direction = -1
	art.flip_h = (player.position.x < position.x) if (boss or archer) and engaged else direction < 0
	var travel := position.x - previous_x
	if boss:
		cast_release = maxf(0.0, cast_release - delta)
	else:
		art.texture = (BOWS if archer else BONES)[int(phase*6.0)%2]
	if (boss or archer) and engaged:
		ranged_attack(delta*slow,player)
		if boss and sovereign and boss_stage == 2:
			summon_timer -= delta
			if summon_timer <= 0.0:
				summon_timer = 10.0
				summon_skeleton_archers(player)
			pillar_timer -= delta * slow
			if pillar_timer <= 0.0:
				pillar_timer = 5.6
				spawn_ground_pillar(player)
			teleport_timer -= delta * slow
			if teleport_timer<=0.34 and not blink_warned:
				blink_warned = true
				AudioManager.cue(&"blink_warn",global_position,-5,1800,AudioManager.Layer.WARNING)
			if teleport_timer <= 0.0 and not aiming:
				blink_warned = false
				teleport_timer = 7.6
				shadow_teleport(player)
	else:
		aiming = false
		shot_timer = maxf(shot_timer,0.7)
	if boss:
		animate_boss(travel)
	if boss and sovereign and boss_stage == 2:
		if flash > 0:
			art.modulate = Color("#ffd7b1")
		elif aiming:
			art.modulate = Color("#ff94ba")
		elif chilled > 0:
			art.modulate = Color("#8ad8fa")
		elif burn_left > 0:
			art.modulate = Color("#ffa57e")
		else:
			art.modulate = Color.WHITE.lerp(Color("#ff78a8"), 0.30 + 0.22 * sin(phase * 7.5))
	else:
		art.modulate = Color("#ffd7b1") if flash>0 or aiming else (Color("#8ad8fa") if chilled>0 else (Color("#ffa57e") if burn_left>0 else Color.WHITE))
	if absf(player.position.x-position.x)<(62 if boss else 39) and absf(player.position.y-32-position.y+hit_height)<hit_radius+16:
		if not boss and player.immunity<=0:
			AudioManager.cue(&"melee",global_position,-16,430,AudioManager.Layer.ACTION,0.65)
		player.take_hit()
	for ally in get_tree().get_nodes_in_group("allies"):
		if absf(ally.global_position.x - global_position.x) < (42.0 if boss else 32.0) and absf(ally.global_position.y - 20.0 - global_position.y + hit_height) < hit_radius + 12.0:
			ally.take_hit()
	queue_redraw()

func aim_duration() -> float:
	if boss and sovereign:
		return 0.42 if boss_stage == 2 else 0.48
	return 0.62

func ranged_attack(delta: float, player: CharacterBody2D) -> void:
	if vault >= 0:
		vault_attack(delta,player)
		return
	var origin := global_position+Vector2(-32 if art.flip_h else 32,-hit_height)
	var target := player.global_position-Vector2(0,34)
	if not aiming:
		var sight := PhysicsRayQueryParameters2D.create(origin,target,3)
		sight.exclude = [player.get_rid()]
		if not get_world_2d().direct_space_state.intersect_ray(sight).is_empty():
			return
	var aim_lead := aim_duration()
	shot_timer -= delta
	if shot_timer<=aim_lead and not aiming:
		aiming = true
		aim_direction = origin.direction_to(target)
		AudioManager.cue(&"valmor_aim" if boss else &"bow_draw",origin,-12 if boss else -18,1000)
	if shot_timer<=0:
		if boss:
			cast_release = 0.12
		var shot_sound := &"arrow" if archer else (&"valmor_volley" if sovereign and boss_stage==2 else &"valmor_shot")
		AudioManager.cue(shot_sound,origin,-9 if boss else -15,1200)
		if boss and sovereign:
			if boss_stage == 2:
				for spread in [-0.27, 0.0, 0.27]:
					var bolt = preload("res://Scripts/Spell.gd").new()
					bolt.custom_speed = SOVEREIGN_PHASE2_BOLT_SPEED
					bolt.custom_tint = Color("#ff477e")
					bolt.bolt_scale = 1.25
					bolt.caster = self
					bolt.chilled_shot = chilled > 0.0
					bolt.chill_speed_mult = 0.80
					get_parent().add_child(bolt)
					bolt.launch(origin, aim_direction.rotated(spread), true)
				shot_timer = 1.25
			else:
				var bolt = preload("res://Scripts/Spell.gd").new()
				bolt.custom_speed = SOVEREIGN_PHASE1_BOLT_SPEED
				bolt.custom_tint = Color("#d68fff")
				bolt.caster = self
				bolt.chilled_shot = chilled > 0.0
				bolt.chill_speed_mult = chill_bolt_mult
				get_parent().add_child(bolt)
				bolt.launch(origin, aim_direction, true)
				shot_timer = 1.55
		else:
			var bolt = preload("res://Scripts/Spell.gd").new()
			bolt.arrow = archer
			bolt.caster = self
			bolt.chilled_shot = chilled > 0.0
			bolt.chill_speed_mult = chill_bolt_mult
			get_parent().add_child(bolt)
			bolt.launch(origin,aim_direction,true)
			shot_timer = 2.7 if archer else 2.15
		aiming = false

func vault_attack(delta: float, player: CharacterBody2D) -> void:
	shot_timer -= delta
	var origin := global_position - Vector2(0, hit_height)
	if shot_timer <= 0.62 and not aiming:
		aiming = true
		aim_direction = origin.direction_to(player.global_position - Vector2(0,32))
		AudioManager.cue(&"valmor_aim",origin,-15)
	if shot_timer > 0:
		return
	var spread: Array = [[0.0],[0.0],[-0.18,0.18],[-0.24,0.0,0.24]][vault]
	for angle in spread:
		var shot := preload("res://Scripts/Spell.gd").new()
		shot.caster = self
		shot.custom_tint = [Color("#bed27c"),Color("#ffba70"),Color("#93efff"),Color("#df91ff")][vault]
		shot.custom_speed = [180.0,310.0,280.0,325.0][vault]
		get_parent().add_child(shot)
		shot.launch(origin,aim_direction.rotated(angle),true)
	AudioManager.cue(&"valmor_shot",origin,-13)
	aiming = false
	shot_timer = [3.2,2.15,2.0,1.85][vault]

func summon_skeleton_archers(player: CharacterBody2D) -> void:
	var alive: Array = []
	for m in summoned_archers:
		if is_instance_valid(m) and float(m.get("hp")) > 0.0:
			alive.append(m)
	summoned_archers = alive
	var slots := mini(2, 4 - summoned_archers.size())
	if slots <= 0:
		return
	AudioManager.cue(&"summon",global_position,-8,1500,AudioManager.Layer.WARNING)
	var chosen_x: Array[float] = []
	var candidates: Array[float] = [
		home.x - 300.0,
		home.x + 210.0,
		home.x - 165.0,
		home.x + 110.0,
		home.x - 360.0,
		home.x + 260.0
	]
	for cx in candidates:
		if chosen_x.size() >= slots:
			break
		if absf(cx - player.global_position.x) < 130.0:
			continue
		var too_close := false
		for prev_x in chosen_x:
			if absf(cx - prev_x) < 150.0:
				too_close = true
				break
		if not too_close:
			chosen_x.append(cx)
	if chosen_x.size() < slots:
		for cx in [home.x - 280.0, home.x + 200.0]:
			if chosen_x.size() >= slots:
				break
			if not chosen_x.has(cx):
				chosen_x.append(cx)
	var enemy_script := get_script() as GDScript
	for sx in chosen_x:
		var sy := home.y
		var ray := PhysicsRayQueryParameters2D.create(Vector2(sx, home.y - 60.0), Vector2(sx, home.y + 80.0), 1)
		var hit := get_world_2d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():
			var hit_pos: Vector2 = hit["position"]
			sy = hit_pos.y
		var minion: Node2D = enemy_script.new()
		minion.set("archer", true)
		minion.set("boss", false)
		minion.set("sovereign", false)
		minion.set("summoned", true)
		minion.set("rise_timer", RISE_DURATION)
		minion.set("patrol", 55.0)
		minion.position = Vector2(sx, sy)
		get_parent().add_child(minion)
		summoned_archers.append(minion)
	GameManager.notice.emit(GameManager.tx("Valmor yerden iskelet okçuları çağırdı!", "Valmor summoned skeleton archers from below!"))

func spawn_ground_pillar(player: CharacterBody2D) -> void:
	var px := clampf(player.global_position.x, home.x - 680.0, home.x + 500.0)
	var py := home.y
	var ray := PhysicsRayQueryParameters2D.create(Vector2(px, player.global_position.y - 24.0), Vector2(px, player.global_position.y + 320.0), 3)
	ray.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty():
		var hit_pos: Vector2 = hit["position"]
		py = hit_pos.y
	AudioManager.cue(&"pillar_warn",Vector2(px,py),-5,1500,AudioManager.Layer.WARNING)
	pillars.append({"pos": Vector2(px, py), "age": 0.0})

func update_pillars(delta: float, player: CharacterBody2D) -> void:
	if pillars.is_empty():
		return
	var next_pillars: Array[Dictionary] = []
	for p in pillars:
		var age: float = p["age"] + delta
		var pos: Vector2 = p["pos"]
		if float(p["age"])<1.50 and age>=1.50:
			AudioManager.cue(&"pillar_rise",pos,-7,1500,AudioManager.Layer.WARNING)
		if age >= 1.50 and age <= 2.00:
			if absf(player.global_position.x - pos.x) < 28.0 and player.global_position.y > pos.y - 200.0 and player.global_position.y - 60.0 < pos.y:
				player.take_hit()
			for ally in get_tree().get_nodes_in_group("allies"):
				if absf(ally.global_position.x - pos.x) < 30.0 and ally.global_position.y > pos.y - 200.0 and ally.global_position.y - 36.0 < pos.y:
					ally.take_hit()
		if age < 2.30:
			p["age"] = age
			next_pillars.append(p)
	pillars = next_pillars

func shadow_teleport(player: CharacterBody2D) -> void:
	var left_spot := home.x - 245.0
	var right_spot := home.x + 215.0
	var target_x := left_spot if player.global_position.x > home.x else right_spot
	if absf(target_x - player.global_position.x) < 180.0:
		target_x = right_spot if target_x == left_spot else left_spot
	var ray := PhysicsRayQueryParameters2D.create(Vector2(target_x, home.y - 60.0), Vector2(target_x, home.y + 80.0), 1)
	if get_world_2d().direct_space_state.intersect_ray(ray).is_empty():
		return
	blink_from = global_position
	position.x = target_x
	AudioManager.cue(&"blink",global_position,-9,1500,AudioManager.Layer.WARNING)
	blink_flash = 0.5
	direction = 1 if player.position.x > position.x else -1
	shot_timer = minf(shot_timer, 0.72)

func update_aura_sparks(delta: float, burst_mode: bool) -> void:
	var next_sparks: Array[Dictionary] = []
	for s in aura_sparks:
		var age: float = s["age"] + delta
		var life: float = s["life"]
		if age < life:
			var pos: Vector2 = s["pos"]
			var vel: Vector2 = s["vel"]
			s["pos"] = pos + vel * delta
			s["age"] = age
			next_sparks.append(s)
	aura_sparks = next_sparks
	var target_count := 24 if burst_mode else 12
	while aura_sparks.size() < target_count:
		var angle := randf() * TAU
		var sx := cos(angle) * randf_range(16.0, 56.0)
		var sy := randf_range(-10.0, 4.0) if not burst_mode else randf_range(-hit_height * 1.4, 0.0)
		var vx := (cos(angle) * randf_range(55.0, 120.0)) if burst_mode else randf_range(-18.0, 18.0)
		var vy := randf_range(-115.0, -55.0)
		var col := Color("#ff477e") if randf() > 0.42 else Color("#c96eff")
		aura_sparks.append({
			"pos": Vector2(sx, sy),
			"vel": Vector2(vx, vy),
			"age": 0.0,
			"life": randf_range(0.45, 0.95),
			"size": randf_range(3.0, 5.5),
			"color": col
		})

func cleanup_summons() -> void:
	for m in summoned_archers:
		if is_instance_valid(m):
			m.remove_from_group("foes")
			m.queue_free()
	summoned_archers.clear()
	pillars.clear()

func receive_spell(element: int, power: int, special := false, shot_direction := 1.0) -> void:
	if hp <= 0 or enrage_timer > 0.0:
		return
	if not boss:
		AudioManager.cue(&"bone_hit",global_position,-15,680,AudioManager.Layer.ACTION,0.16)
	var enraged_sovereign := boss and sovereign and boss_stage == 2
	match element:
		0:
			if burn_left <= 0:
				burn_tick = 0.5
			burn_left = maxf(burn_left,3.0 if special else 2.0)
			burn_damage = 1.5*power
			var fire_col: Color = GameManager.COLORS[0]
			lose_hp((16+3*power) if special else GameManager.staff_hit(element,power-1), fire_col, special, false)
		1:
			var ice_dur := 1.0 + 0.25 * power
			chilled = 1.1 if enraged_sovereign else ice_dur
			chill_slow = clampf(0.90 - 0.10 * power, 0.50, 0.80)
			chill_bolt_mult = 0.80 if enraged_sovereign else clampf(0.85 - 0.05 * power, 0.65, 0.80)
			if special:
				AudioManager.cue(&"freeze",global_position,-13)
				frozen = 0.8 if enraged_sovereign else ice_dur
				aiming = false
				shot_timer = maxf(shot_timer,0.7)
			var ice_col: Color = GameManager.COLORS[1]
			lose_hp((8+4*power) if special else GameManager.staff_hit(element,power-1), ice_col, special, false)
		2:
			var earth_col: Color = GameManager.COLORS[2]
			lose_hp(GameManager.staff_hit(element,power-1), earth_col, special, false)

		3:
			if special:
				wind.begin(self, power, hit_height)
				aiming = false
			else:
				var span := patrol + 75.0 if sovereign and boss_stage == 2 else patrol
				wind.push(self, power, shot_direction, hit_radius * 0.5, home.x - span, home.x + span)
				lose_hp(GameManager.staff_hit(element,power-1), GameManager.COLORS[3])

func lose_hp(amount: float, tint := Color("#e8d9a8"), big := false, small := false, spell_damage := true) -> void:
	if hp<=0 or enrage_timer > 0.0:
		return
	if spell_damage and vault != 0:
		amount = roundf(amount * (1.0 + GameManager.adventure.bonus("power")) * 10.0) / 10.0
	if amount > 0.0 and get_parent():
		var top_y := (art.texture.get_height() * art.scale.y + (26.0 if boss else 12.0)) if art.texture else (hit_height * 2.0)
		var popup: Node2D = DAMAGE_POPUP.new()
		get_parent().add_child(popup)
		popup.call("setup", global_position + Vector2(0.0, -top_y), amount, tint, big, small)
	time_unhurt = 0.0
	hp = maxf(0,hp-amount)
	flash = 0.16
	if hp<=0:
		if boss and sovereign and boss_stage == 1:
			AudioManager.cue(&"crown",global_position,-4,1800,AudioManager.Layer.WARNING)
			boss_stage = 2
			max_hp = SOVEREIGN_PHASE2_HP
			hp = SOVEREIGN_PHASE2_HP
			enrage_timer = ENRAGE_DURATION
			cast_release = 0.0
			burn_left = 0.0
			chilled = 0.0
			frozen = 0.0
			aiming = false
			shot_timer = 0.85
			summon_timer = 2.5
			pillar_timer = 4.2
			teleport_timer = 7.6
			GameManager.notice.emit(GameManager.tx("Valmor hiddetlendi! İkinci mühür kırıldı!", "Valmor is enraged! The second seal has shattered!"))
			queue_redraw()
			return
		if not summoned:
			var progress = GameManager.adventure
			if progress.state.guild:
				progress.state.kills += 1
			progress.earn(65 if boss else 30)
		if vault >= 0:
			remove_from_group("foes")
			AudioManager.local(&"boss_fall")
			GameManager.notice.emit(GameManager.tx("Sandığın mührü kırıldı. Sağda E ile aç.","Chest unsealed. Press E on the right."))
			queue_free()
			return
		if boss:
			Badges.award("valmor" if sovereign else "echo")
		elif archer:
			Badges.award("archer")
		if boss and sovereign:
			cleanup_summons()
		AudioManager.cue(&"boss_fall" if boss else &"bones_fall",global_position,-7 if boss else -16,1100)
		remove_from_group("foes")
		if not summoned:
			GameManager.enemies = maxi(0,GameManager.enemies-1)
			GameManager.changed.emit()
		if boss:
			GameManager.notice.emit(GameManager.tx("Valmor’un tacı kırıldı. Geçitteki arıtıcıyı çalıştır.", "Valmor’s crown shattered. Activate the purifier at the gate.") if sovereign else GameManager.tx("Yankı dağıldı. Valmor’un izi kuzey kulesine çıkıyor.", "The echo dispersed. Valmor’s trail leads to the northern tower."))
		queue_free()
	queue_redraw()

func _draw() -> void:
	# Summoned skeleton archer emerging rune circle on floor
	if rise_timer > 0.0:
		var t := clampf(rise_timer / RISE_DURATION, 0.0, 1.0)
		draw_set_transform(Vector2(0, 2), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 30.0 * (0.6 + 0.4 * t), Color(0.68, 0.32, 0.96, 0.35 * t))
		draw_arc(Vector2.ZERO, 34.0, 0.0, TAU, 24, Color(0.55, 0.95, 0.72, 0.85 * t), 2.5)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for i in range(-2, 3):
			draw_line(Vector2(i * 9.0, 0.0), Vector2(i * 9.0, -54.0 * t), Color(0.76, 0.46, 1.0, 0.45 * t), 2.0)
	# Final boss enraged ground circle, body aura, sparks, shockwaves, teleport rift & ground pillars
	if boss and sovereign:
		if boss_stage == 2:
			var pulse := 0.5 + 0.5 * sin(phase * 7.0)
			# Perspective crimson-violet ritual circle on the floor beneath Valmor
			draw_set_transform(Vector2(0, 3), 0.0, Vector2(1.0, 0.28))
			draw_circle(Vector2.ZERO, 54.0 + pulse * 6.0, Color(0.88, 0.14, 0.42, 0.18 + 0.08 * pulse))
			draw_arc(Vector2.ZERO, 58.0 + pulse * 5.0, 0.0, TAU, 32, Color(1.0, 0.28, 0.50, 0.78), 3.0)
			draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 24, Color(0.78, 0.38, 1.0, 0.65), 2.0)
			for i in range(8):
				var ang := phase * 1.8 + i * (TAU / 8.0)
				draw_line(Vector2(cos(ang), sin(ang)) * 40.0, Vector2(cos(ang), sin(ang)) * 58.0, Color(1.0, 0.55, 0.74, 0.7), 2.0)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			# Surrounding body rage aura
			draw_circle(Vector2(0, -hit_height), 52.0 + pulse * 7.0, Color(0.95, 0.18, 0.48, 0.14 + 0.06 * pulse))
			draw_arc(Vector2(0, -hit_height), 56.0 + pulse * 6.0, 0.0, TAU, 28, Color(0.95, 0.28, 0.58, 0.38), 2.0)
			# Rising rage sparks
			for s in aura_sparks:
				var sa := 1.0 - (float(s["age"]) / float(s["life"]))
				var sp: Vector2 = s["pos"]
				var sz: float = s["size"]
				var sc: Color = s["color"]
				draw_rect(Rect2(sp.x - sz * 0.5, sp.y - sz * 0.5, sz, sz), Color(sc.r, sc.g, sc.b, sa * 0.9))
			# Phase 2 transformation expanding shockwaves
			if enrage_timer > 0.0:
				var prog := 1.0 - enrage_timer / ENRAGE_DURATION
				var r1 := lerpf(24.0, 195.0, prog)
				var r2 := lerpf(10.0, 130.0, clampf(prog * 1.2, 0.0, 1.0))
				draw_arc(Vector2(0, -hit_height), r1, 0.0, TAU, 36, Color(1.0, 0.26, 0.52, (1.0 - prog) * 0.95), 5.0)
				draw_arc(Vector2(0, -hit_height), r2, 0.0, TAU, 32, Color(0.84, 0.48, 1.0, (1.0 - prog) * 0.85), 3.5)
				draw_circle(Vector2(0, -hit_height), 72.0 * (1.0 - prog), Color(1.0, 0.6, 0.82, (1.0 - prog) * 0.32))
		# Shadow teleport departure & arrival rifts
		if blink_flash > 0.0:
			var bt := blink_flash / 0.5
			var from_local := to_local(blink_from)
			draw_arc(from_local + Vector2(0, -hit_height), 48.0 * bt, 0.0, TAU, 24, Color(0.76, 0.32, 1.0, bt * 0.85), 3.0)
			draw_line(from_local + Vector2(0, -hit_height * 1.8), from_local, Color(1.0, 0.35, 0.65, bt * 0.6), 6.0 * bt)
			draw_arc(Vector2(0, -hit_height), 62.0 * (1.0 - bt * 0.5), 0.0, TAU, 24, Color(1.0, 0.35, 0.62, bt * 0.8), 3.0)
		# Ground arcane pillars (1.5s clear warning -> 0.5s eruption -> 0.3s fade)
		for p in pillars:
			var p_pos: Vector2 = p["pos"]
			var lp := to_local(p_pos)
			var age: float = p["age"]
			if age < 1.50:
				var wprog := age / 1.50
				var freq := lerpf(10.0, 34.0, wprog)
				var blink := 0.55 + 0.45 * sin(age * freq)
				var urgent := wprog > 0.72
				var warn_col := Color("#ffe08a") if urgent else Color("#ff4d7d")
				var half_w := lerpf(32.0, 24.0, wprog)
				# Bright vertical danger corridor & converging edge lines
				draw_rect(Rect2(lp.x - half_w, lp.y - 205.0, half_w * 2.0, 205.0), Color(warn_col.r, warn_col.g, warn_col.b, 0.08 + 0.14 * wprog * blink))
				draw_dashed_line(Vector2(lp.x - half_w, lp.y), Vector2(lp.x - half_w, lp.y - 205.0), Color(warn_col.r, warn_col.g, warn_col.b, 0.55 + 0.35 * blink), 2.0, 8.0)
				draw_dashed_line(Vector2(lp.x + half_w, lp.y), Vector2(lp.x + half_w, lp.y - 205.0), Color(warn_col.r, warn_col.g, warn_col.b, 0.55 + 0.35 * blink), 2.0, 8.0)
				# Bright ground warning bar & pulsing ritual ring
				draw_rect(Rect2(lp.x - 34.0, lp.y - 5.0, 68.0, 7.0), Color(warn_col.r, warn_col.g, warn_col.b, 0.75 + 0.25 * blink))
				draw_set_transform(lp + Vector2(0, 2), 0.0, Vector2(1.0, 0.34))
				draw_circle(Vector2.ZERO, 38.0 * (0.35 + 0.65 * wprog), Color(warn_col.r, warn_col.g, warn_col.b, 0.38 * blink))
				draw_arc(Vector2.ZERO, 38.0, 0.0, TAU, 28, Color(warn_col.r, warn_col.g, warn_col.b, 0.95), 3.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				# Floating warning sigil above the spot
				var sigil_y := lp.y - 38.0 - sin(age * 9.0) * 4.0
				var sigil := PackedVector2Array([Vector2(lp.x, sigil_y - 10.0), Vector2(lp.x + 8.0, sigil_y), Vector2(lp.x, sigil_y + 10.0), Vector2(lp.x - 8.0, sigil_y)])
				draw_colored_polygon(sigil, Color(warn_col.r, warn_col.g, warn_col.b, 0.85 * blink))
				draw_rect(Rect2(lp.x - 1.5, sigil_y - 5.0, 3.0, 6.0), Color("#140f1d"))
				draw_rect(Rect2(lp.x - 1.5, sigil_y + 3.0, 3.0, 2.5), Color("#140f1d"))
				# Rising sparks inside the warning zone
				for k in range(-2, 3):
					var ry := -fposmod(age * 130.0 + (k + 3) * 32.0, 175.0)
					draw_rect(Rect2(lp.x + k * 11.0 - 2.0, lp.y + ry, 4.0, 8.0), Color(warn_col.r, warn_col.g, warn_col.b, 0.85))
			elif age <= 2.00:
				var ep := 0.85 + 0.15 * sin(age * 45.0)
				draw_rect(Rect2(lp.x - 25.0 * ep, lp.y - 205.0, 50.0 * ep, 205.0), Color(0.86, 0.14, 0.46, 0.48))
				draw_rect(Rect2(lp.x - 14.0 * ep, lp.y - 205.0, 28.0 * ep, 205.0), Color(1.0, 0.36, 0.66, 0.78))
				draw_rect(Rect2(lp.x - 5.0, lp.y - 205.0, 10.0, 205.0), Color(1.0, 0.92, 0.96, 0.95))
				draw_set_transform(lp + Vector2(0, 2), 0.0, Vector2(1.0, 0.32))
				draw_arc(Vector2.ZERO, 42.0 * ep, 0.0, TAU, 24, Color(1.0, 0.65, 0.82, 0.9), 3.5)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				var fade := clampf(1.0 - (age - 2.00) / 0.30, 0.0, 1.0)
				draw_rect(Rect2(lp.x - 16.0 * fade, lp.y - 190.0, 32.0 * fade, 190.0), Color(0.86, 0.22, 0.56, 0.42 * fade))
	if aiming and frozen<=0 and enrage_timer<=0.0:
		var origin := Vector2(-32 if art.flip_h else 32,-hit_height)
		if boss and sovereign and boss_stage == 2:
			for spread in [-0.27, 0.0, 0.27]:
				draw_dashed_line(origin, origin + aim_direction.rotated(spread) * 145.0, Color("#ff6b9d"), 2.5, 8)
		elif boss and sovereign:
			draw_dashed_line(origin, origin + aim_direction * 135.0, Color("#e0a6ff"), 2.0, 8)
		else:
			draw_dashed_line(origin,origin+aim_direction*120,Color("#ffc881"),2,8)
	if frozen>0:
		var poly := PackedVector2Array([Vector2(-hit_radius*0.70,0),Vector2(-hit_radius,-hit_height),Vector2(-15,-hit_height*2),Vector2(5,-hit_height*2-8),Vector2(hit_radius,-hit_height*1.4),Vector2(hit_radius*0.77,-4)])
		draw_colored_polygon(poly,Color(0.43,0.82,1,0.36))
		poly.append(poly[0])
		draw_polyline(poly,Color("#c4eeff"),3)
	if boss and sovereign:
		if hp < max_hp or boss_stage == 2 or engaged:
			var w := 116.0
			var h := 8.0
			var y := -int(art.texture.get_height()*art.scale.y)-18
			var bar_x := -w / 2.0
			draw_rect(Rect2(bar_x - 2.0, y - 2.0, w + 4.0, h + 4.0), Color("#140f1d"))
			draw_rect(Rect2(bar_x - 2.0, y - 2.0, w + 4.0, h + 4.0), Color("#ff4d84") if boss_stage == 2 else Color("#caa2ff"), false, 1.0)
			if boss_stage == 1:
				# Second crimson bar visible underneath as backing layer
				draw_rect(Rect2(bar_x, y, w, h), Color("#5c1630"))
				draw_rect(Rect2(bar_x, y, w, 2.0), Color("#852246"))
				var fill_w := w * clampf(hp / max_hp, 0.0, 1.0)
				draw_rect(Rect2(bar_x, y, fill_w, h), Color("#c678ff"))
				draw_rect(Rect2(bar_x, y, fill_w, 2.0), Color("#f1d4ff"))
			else:
				draw_rect(Rect2(bar_x, y, w, h), Color("#241526"))
				var ratio := (1.0 - enrage_timer / ENRAGE_DURATION) if enrage_timer > 0.0 else clampf(hp / max_hp, 0.0, 1.0)
				var fill_w := w * clampf(ratio, 0.0, 1.0)
				draw_rect(Rect2(bar_x, y, fill_w, h), Color("#ff2e63"))
				draw_rect(Rect2(bar_x, y, fill_w, 2.0), Color("#ffa6c1"))
			# Two phase diamond gems on the left of the health bar
			var gem_y := y + h * 0.5
			var gem1 := PackedVector2Array([Vector2(bar_x - 10, gem_y - 5), Vector2(bar_x - 5, gem_y), Vector2(bar_x - 10, gem_y + 5), Vector2(bar_x - 15, gem_y)])
			var gem2 := PackedVector2Array([Vector2(bar_x - 21, gem_y - 5), Vector2(bar_x - 16, gem_y), Vector2(bar_x - 21, gem_y + 5), Vector2(bar_x - 26, gem_y)])
			draw_colored_polygon(gem2, Color("#ff3366"))
			draw_colored_polygon(gem1, Color("#d896ff") if boss_stage == 1 else Color("#2a1e33"))
	elif hp<max_hp or (boss and engaged):
		var w := 80 if boss else 38
		var y := -int(art.texture.get_height()*art.scale.y)-12
		draw_rect(Rect2(-w/2.0,y,w,5),Color("#211e2c"))
		draw_rect(Rect2(-w/2.0+1,y+1,(w-2)*hp/max_hp,3),Color("#e9a77a"))
