extends RefCounted

# Keep the target in range of a grounded wind shard.
const LIFT_PX := 36.0
const PUSH_PX := [10, 11, 12, 13]

var remaining := 0.0
var duration := 0.0
var floor_y := 0.0
var height := 0.0

func begin(target: Node2D, power: int, hit_height: float) -> void:
	if remaining <= 0:
		floor_y = target.position.y
	duration = 0.25 + 0.25 * power
	remaining = duration
	var head := target.global_position + Vector2(0, floor_y - target.position.y - hit_height * 1.7)
	var ray := PhysicsRayQueryParameters2D.create(head, head + Vector2.UP * LIFT_PX, 1)
	var roof := target.get_world_2d().direct_space_state.intersect_ray(ray)
	height = maxf(0, head.y - roof.position.y - 3) if not roof.is_empty() else LIFT_PX

func advance(target: Node2D, delta: float) -> bool:
	if remaining <= 0:
		return false
	remaining = maxf(0, remaining - delta)
	# Keep the short base lift level until the follow-up shot reaches the target.
	var rise := (duration - remaining) / 0.10
	var fall := remaining / (0.05 if duration <= 0.5 else 0.10)
	var ramp := clampf(minf(rise, fall), 0, 1)
	target.position.y = floor_y - height * sin(ramp * PI * 0.5)
	return true

func push(target: Node2D, power: int, direction: float, radius: float, low: float, high: float) -> void:
	var reach: float = PUSH_PX[clampi(power - 1, 0, 3)]
	var edge := target.global_position + Vector2(direction * radius, -18)
	var ray := PhysicsRayQueryParameters2D.create(edge, edge + Vector2(direction * reach, 0), 1)
	var wall := target.get_world_2d().direct_space_state.intersect_ray(ray)
	var distance := maxf(0, absf(wall.position.x - edge.x) - 1) if not wall.is_empty() else reach
	target.position.x = clampf(target.position.x + direction * distance, low, high)
