extends Node2D

const ART := preload("res://Assets/Cistern/rootling.png")
var side := 1
var age := 0.0
var next_strike := 1.5
var facing := 1
var attack_glow := 0.0
var lash := Vector2.ZERO

func _ready() -> void:
	add_to_group("summons")
	z_index = 3

func _physics_process(delta: float) -> void:
	if GameManager.busy or GameManager.modal:
		return
	age += delta
	attack_glow = maxf(0,attack_glow-delta)
	var target: Node2D
	var nearest := 650.0
	for foe in get_tree().get_nodes_in_group("foes"):
		var dist := global_position.distance_to(foe.global_position)
		if dist < nearest:
			nearest = dist
			target = foe
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if not player:
		queue_free()
		return
	var anchor := target if target else player
	var goal := anchor.global_position + Vector2(side*(32 if target else 50),0)
	var dx := goal.x - global_position.x
	if absf(dx) > 2:
		facing = 1 if dx>0 else -1
	var next_x := move_toward(global_position.x,goal.x,delta*280)
	# Roots travel under the soil and emerge on the target's nearest walkable surface.
	var ray := PhysicsRayQueryParameters2D.create(Vector2(next_x,goal.y-40),Vector2(next_x,goal.y+440),3)
	ray.exclude = [player.get_rid()]
	var ground := get_world_2d().direct_space_state.intersect_ray(ray)
	visible = not ground.is_empty()
	position.x = next_x
	if visible:
		position.y = ground.position.y
	if age + 0.0001 >= next_strike:
		next_strike += 1.5
		if visible and target and global_position.distance_to(target.global_position) < 128:
			lash = to_local(target.global_position - Vector2(0,target.hit_height))
			attack_glow = 0.20
			AudioManager.cue(&"lash",global_position,-17)
			target.lose_hp(4.0 * (1 + GameManager.ranks[2]))
	if age + 0.0001 >= 6.0:
		queue_free()
	queue_redraw()

func _draw() -> void:
	if attack_glow > 0:
		draw_polyline(PackedVector2Array([Vector2(0,-24),lash*0.5+Vector2(0,-19),lash]),Color("#bfe2a1"),3)
	var size_y := 44.0 * minf(1.0,age*5.0) * clampf((6.0-age)*4.0,0.0,1.0)
	draw_set_transform(Vector2(0,sin(age*13)*2-2),0,Vector2(facing,1))
	draw_texture_rect(ART,Rect2(-20,-size_y,40,size_y),false)
