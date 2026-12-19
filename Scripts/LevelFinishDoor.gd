extends Area2D

func _ready() -> void:
	GameManager.changed.connect(check_occupied_gate)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player"):
		GameManager.enter_gate()

# A nearby pickup or the last enemy can unlock a gate while Coco stands in it.
func check_occupied_gate() -> void:
	if not is_inside_tree() or GameManager.in_spirit or not monitoring or GameManager.busy or GameManager.modal:
		return
	if GameManager.potions < GameManager.QUOTAS[GameManager.level-1] or GameManager.enemies > 0:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("Player"):
			GameManager.enter_gate.call_deferred()
			return
