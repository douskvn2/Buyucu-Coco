extends Node2D

var travel := Vector2.ZERO
var hostile := false
var special := false
var arrow := false
var custom_speed := 0.0
var custom_tint := Color.TRANSPARENT
var bolt_scale := 1.0
var caster: Node2D
var chilled_shot := false
var chill_speed_mult := 0.65
var _was_frosty := false
var age := 0.0
var burst := -1.0
var element := -1
var power := 1
var tint := Color.WHITE
var lifted := {}
const BLAST_RADIUS := 149.0
const WIND_SHARD_RADIUS := 6.0

func launch(origin: Vector2, direction: Vector2, enemy: bool) -> void:
	global_position = origin
	hostile = enemy
	element = -1 if enemy else GameManager.element
	power = 1 + GameManager.rank_value
	var base_speed := (345.0 if arrow else 265.0) if enemy else (610.0 if special else 720.0)
	var speed := custom_speed if custom_speed > 0.0 else base_speed
	if element == 3 and special:
		speed = 360.0
	travel = direction.normalized() * speed
	rotation = 0.0 if element == 3 and special else direction.angle()
	tint = custom_tint if custom_tint.a > 0.0 else (Color("#ef997d") if enemy else GameManager.COLORS[element])
	z_index = 4

func _physics_process(delta: float) -> void:
	if GameManager.busy or GameManager.modal:
		return
	if burst >= 0:
		burst += delta
		if burst >= 0.28:
			queue_free()
		queue_redraw()
		return
	age += delta
	if not hostile and not special and element in [0, 1, 2]:
		queue_redraw()
	if age > (4.0 if hostile else 1.3):
		impact(null)
		return
	var frosty_now := hostile and (chilled_shot or (is_instance_valid(caster) and float(caster.get("chilled")) > 0.0))
	if frosty_now != _was_frosty:
		_was_frosty = frosty_now
		queue_redraw()
	var move_mult := 1.0
	if frosty_now:
		if is_instance_valid(caster) and float(caster.get("chilled")) > 0.0:
			move_mult = float(caster.get("chill_bolt_mult"))
		else:
			move_mult = chill_speed_mult
	var end := global_position + travel*delta*move_mult
	var query := PhysicsRayQueryParameters2D.create(global_position,end,3)
	query.hit_from_inside = true
	var player := get_tree().get_first_node_in_group("Player") as CollisionObject2D
	if not hostile and player:
		query.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	var stop: Vector2 = hit.get("position",end)
	if element == 3 and special:
		for foe in get_tree().get_nodes_in_group("foes"):
			var id: int = foe.get_instance_id()
			var center: Vector2 = foe.global_position - Vector2(0, foe.hit_height)
			if not lifted.has(id) and absf(center.y - stop.y) <= foe.hit_radius + 26 and absf(center.x - stop.x) <= foe.hit_radius + 15:
				foe.receive_spell(element, power, true, signf(travel.x))
				lifted[id] = true
		global_position = stop
		queue_redraw()
		if not hit.is_empty():
			queue_free()
		return
	var first: Node2D
	var hit_ally: Node2D
	var nearest := INF
	if not hostile and global_position.distance_squared_to(stop)>0.001:
		for foe in get_tree().get_nodes_in_group("foes"):
			var center: Vector2 = foe.global_position-Vector2(0,foe.hit_height)
			var closest := Geometry2D.get_closest_point_to_segment(center,global_position,stop)
			var distance := global_position.distance_squared_to(center)
			var collision: bool = closest.distance_to(center) <= foe.hit_radius
			if element == 3 and foe.wind.remaining > 0.0:
				# Include the wind shard’s size when it grazes a lifted target.
				var offset := (closest - center).abs()
				collision = maxf(offset.x, offset.y) <= foe.hit_radius + WIND_SHARD_RADIUS
			if collision and distance<nearest:
				first = foe
				nearest = distance
	elif hostile and global_position.distance_squared_to(stop)>0.001:
		for ally in get_tree().get_nodes_in_group("allies"):
			var center: Vector2 = ally.global_position-Vector2(0,ally.hit_height)
			var closest := Geometry2D.get_closest_point_to_segment(center,global_position,stop)
			var distance := global_position.distance_squared_to(center)
			if closest.distance_to(center)<=ally.hit_radius and distance<nearest:
				hit_ally = ally
				nearest = distance
	global_position = stop
	if hit_ally:
		hit_ally.take_hit()
		impact(null)
		return
	if first or not hit.is_empty():
		if hostile and hit.get("collider")==player:
			player.take_hit()
		impact(first)

func impact(target: Node2D) -> void:
	if special and element == 0:
		AudioManager.cue(&"fire_burst",global_position,-10)
		burst = 0
		for foe in get_tree().get_nodes_in_group("foes"):
			if global_position.distance_to(foe.global_position-Vector2(0,foe.hit_height)) <= BLAST_RADIUS:
				foe.receive_spell(0,power,true)
		queue_redraw()
		return
	if target:
		target.receive_spell(element,power,special,signf(travel.x))
	queue_free()

func _draw() -> void:
	if element == 3:
		if special:
			for i in range(6):
				var radius := 5.0 + i * 4.4
				var arc := PackedVector2Array()
				for j in range(19):
					var angle := age * 14 + i * 0.52 + j * 0.30
					arc.append(Vector2(cos(angle) * radius, 30 - i * 11 + sin(angle) * 5 - j * 0.28))
				draw_polyline(arc, Color("#a3bac8") if i % 2 == 0 else Color("#e1eeef"), 3)
		else:
			draw_colored_polygon(PackedVector2Array([Vector2(-17,-5),Vector2(2,-4),Vector2(14,0),Vector2(-2,6),Vector2(2,1)]),Color("#e0ebed"))
			draw_line(Vector2(-24,3),Vector2(-8,2),Color("#98aeba"),2)
		return
	if burst >= 0:
		var factor := clampf(burst/0.28,0,1)
		draw_circle(Vector2.ZERO,BLAST_RADIUS*sqrt(factor),Color(1,0.40,0.13,0.30*(1-factor)))
		draw_arc(Vector2.ZERO,maxf(2,BLAST_RADIUS*sqrt(factor)),0,TAU,30,Color(1,0.7,0.39,1-factor),4)
		return
	var frosty := hostile and (chilled_shot or (is_instance_valid(caster) and float(caster.get("chilled")) > 0.0))
	if arrow:
		if frosty:
			draw_line(Vector2(-20,0),Vector2(14,0),Color(0.61,0.88,0.94,0.45),7)
		draw_line(Vector2(-18,0),Vector2(7,0),Color("#e2c38e"),3)
		draw_colored_polygon(PackedVector2Array([Vector2(4,-4),Vector2(13,0),Vector2(4,4)]),Color("#e8ddbb"))
		draw_line(Vector2(-12,0),Vector2(-18,-4),tint,2)
		return
	if not hostile and not special:
		match element:
			0: draw_ember()
			1: draw_ice_shard()
			2: draw_vine_tip()
		return
	if special:
		draw_set_transform(Vector2.ZERO,0,Vector2(2.4,2.4))
	elif bolt_scale != 1.0:
		draw_set_transform(Vector2.ZERO,0,Vector2(bolt_scale,bolt_scale))
	if frosty:
		draw_circle(Vector2.ZERO,9.0,Color(0.61,0.88,0.94,0.35))
	draw_rect(Rect2(-16,-2,16,4),Color(tint,0.45))
	draw_colored_polygon(PackedVector2Array([Vector2(-8,0),Vector2(-2,-5),Vector2(5,-4),Vector2(9,0),Vector2(3,4),Vector2(-2,4)]),tint)
	draw_rect(Rect2(0,-2,5,3),Color("#fff1cd"))

func draw_ember() -> void:
	var flick := floori(age * 18) % 2
	draw_colored_polygon(PackedVector2Array([
		Vector2(-20 + 5*flick, -6), Vector2(-6,-4), Vector2(-11,-9),
		Vector2(4,-6), Vector2(11,-2), Vector2(12,2), Vector2(6,6),
		Vector2(-6,7), Vector2(-16 + 3*flick,4), Vector2(-9,1)
	]), Color("#c8543c"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-13, -3), Vector2(0, -2), Vector2(-3,-5), Vector2(7,-2),
		Vector2(9,2), Vector2(3,5), Vector2(-7,3)
	]), Color("#ff9a46"))
	draw_rect(Rect2(2,0,6,3), Color("#ffe797"))
	draw_rect(Rect2(-23 + flick*3,2-flick*4,3,2), Color("#f18c44"))

func draw_ice_shard() -> void:
	var tail := Vector2(-13, 1)
	var point := Vector2(15, -2)
	var ridge := Vector2(0, 0)
	draw_colored_polygon(PackedVector2Array([tail, Vector2(-4,-6), point, ridge]), Color("#b4f1f3"))
	draw_colored_polygon(PackedVector2Array([tail, ridge, point, Vector2(-4,7)]), Color("#537eaa"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4,7), ridge, point]), Color("#78bdde"))
	draw_line(Vector2(-5,-4),point,Color("#eefbfc"),1.5)
	var glint := floori(age*10) % 2
	draw_rect(Rect2(-20 - 2*glint,-4 + 3*glint,3,2), Color("#a4d4e5"))

func draw_vine_tip() -> void:
	var sway := roundf(3.0 * sin(age * 28.0))
	var stem := PackedVector2Array([Vector2(-20,sway),Vector2(-14,3+sway),
		Vector2(-7,-2),Vector2(-1,1),Vector2(6,0),Vector2(13,-2)])
	draw_polyline(stem, Color("#394a35"),5)
	draw_polyline(stem, Color("#a1b666"),2)
	draw_colored_polygon(PackedVector2Array([Vector2(-3,0),Vector2(-10,-4),
		Vector2(-12,-10),Vector2(-5,-7)]),Color("#7aab68"))
	draw_colored_polygon(PackedVector2Array([Vector2(2,1),Vector2(-3,7),
		Vector2(-9,9),Vector2(-5,3)]),Color("#61966a"))
	draw_colored_polygon(PackedVector2Array([Vector2(4,0),Vector2(9,-5),
		Vector2(15,-3),Vector2(8,3)]),Color("#cab887"))
