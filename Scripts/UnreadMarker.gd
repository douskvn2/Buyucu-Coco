extends Node2D

var elapsed := 0.0

var seen := false
var key: String

func _ready() -> void:
	z_index = 6
	var scene := get_parent().owner
	# Runtime-spawned props have no scene owner; their enclosing stage still supplies the key.
	if scene == null:
		scene = get_parent().get_parent()
		while scene.scene_file_path.is_empty() and scene.get_parent() != get_tree().root:
			scene = scene.get_parent()
	key = scene.scene_file_path + "/" + str(scene.get_path_to(get_parent()))
	seen = GameManager.used_markers.has(key)
	visible = not seen

func consume() -> void:
	GameManager.used_markers[key] = true
	seen = true
	hide()

func _process(delta: float) -> void:
	if is_visible_in_tree():
		elapsed += delta
		queue_redraw()

func _draw() -> void:
	var by := sin(elapsed * 4.2) * 3.5
	var pulse := 0.8 + 0.2 * sin(elapsed * 6.0)
	var diamond := PackedVector2Array([
		Vector2(0.0, by - 11.0),
		Vector2(9.0, by),
		Vector2(0.0, by + 11.0),
		Vector2(-9.0, by)
	])
	draw_colored_polygon(diamond, Color(0.89, 0.72, 0.47, 0.95 * pulse))
	diamond.append(diamond[0])
	draw_polyline(diamond, Color("#3d342b"), 1.5)
	draw_rect(Rect2(-1.5, by - 6.0, 3.0, 7.0), Color("#101e28"))
	draw_rect(Rect2(-1.5, by + 3.0, 3.0, 2.5), Color("#101e28"))
