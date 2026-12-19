extends Node2D

@export_range(1,14) var number := 1
@export var width := 2000
@onready var player: CharacterBody2D = $Player
const MIRA_NOTE := preload("res://Scripts/MiraNote.gd")
const ARCH_CHILD := preload("res://Scripts/ArchChild.gd")
var note: MIRA_NOTE
@onready var child := get_node_or_null("ArchChild") as ARCH_CHILD
var forge_prompted := false
var arena_boon_prompted := false
var in_range := false
var areas := preload("res://Scripts/SideAreas.gd").new()

func _ready() -> void:
	add_child(preload("res://Scripts/PauseMenu.gd").new())
	set_meta("world_width", width)
	$Player/Camera2D.limit_right = width
	$Player/Camera2D.reset_smoothing()
	areas.name = "SideAreas"
	add_child(areas)
	if GameManager.in_spirit:
		set_process(false)
		return
	GameManager.start_stage(number)
	var journal := preload("res://Scripts/Journal.gd").new()
	journal.name = "Journal"
	add_child(journal)
	GameManager.enemies = get_tree().get_nodes_in_group("foes").size()
	GameManager.changed.emit()
	if GameManager.boon == 2:
		ensure_companion_dog()
	if number == 6:
		note = MIRA_NOTE.new()
		note.name = "MiraNote"
		note.position = $Forge.position - Vector2(104, 0)
		add_child(note)
	if number == 14:
		spawn_wounded_soldier()
		if GameManager.boon < 0:
			call_deferred("open_boss_boon")

func _process(_delta: float) -> void:
	if GameManager.busy or GameManager.modal:
		return
	if areas.interact(Input.is_action_just_pressed("Interact")):
		return
	var soldier := get_node_or_null("WoundedSoldier") as Node2D
	var near_soldier := soldier != null and player.position.distance_to(soldier.position) < 82.0
	if soldier:
		soldier.set("nearby", near_soldier)
	var near_note := is_instance_valid(note) and note.can_interact(player, 40)
	var near_child := is_instance_valid(child) and not child.marker.seen and child.can_interact(player, 65)
	var forge := get_node_or_null("Forge") as Node2D
	if forge:
		in_range = player.position.distance_to(forge.position) < (52.0 if number == 6 else 145.0)
		if number != 6 and in_range and not near_note and not forge_prompted and GameManager.element < 0:
			open_forge()
			return
	if Input.is_action_just_pressed("Interact"):
		if near_child:
			GameManager.adventure.state.child = true
			$HUD.message(GameManager.tx("İki Mum görevi başladı! [I] ile görevlerini aç.","Twin Candles started! Press [I] to view quests."),5.0)
			child.marker.consume()
			child.hint.hide()
			child.art.flip_h = player.position.x > child.position.x
			player.facing = 1 if child.position.x >= player.position.x else -1
			player.sprite.flip_h = player.facing < 0
			$HUD.open_child_dialogue(child.leave_for_home)
			return
		if near_note:
			$HUD.open_mira_note()
			note.marker.consume()
			note.queue_free()
			return
		if near_soldier:
			player.set("facing", 1 if soldier.position.x >= player.position.x else -1)
			soldier.set("talked", true)
			Badges.award("guard")
			$HUD.open_soldier_cinematic()
			return
		elif in_range:
			open_forge()
			return
	if number == 14 and GameManager.can_buy_boon() and not arena_boon_prompted and player.position.x >= 2560.0:
		arena_boon_prompted = true
		open_boss_boon()

func open_forge() -> void:
	forge_prompted = true
	$Forge.mark_used()
	$HUD.open_forge()

func open_boss_boon() -> void:
	if has_node("HUD"):
		$HUD.open_boon_choice()

func spawn_wounded_soldier() -> void:
	if has_node("WoundedSoldier"):
		return
	var soldier := preload("res://Scripts/WoundedSoldier.gd").new()
	soldier.name = "WoundedSoldier"
	soldier.position = Vector2(278.0, 448.0)
	add_child(soldier)

func ensure_companion_dog() -> void:
	if has_node("CompanionDog"):
		return
	var dog := preload("res://Scripts/CompanionDog.gd").new()
	dog.name = "CompanionDog"
	dog.position = player.position + Vector2(-44.0, 0.0)
	add_child(dog)
