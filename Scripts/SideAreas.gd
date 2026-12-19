extends Node2D

const AREA_ART := preload("res://Scripts/RoomArt.gd")
const SPELL := preload("res://Scripts/Spell.gd")
const ENEMY := preload("res://Scripts/Enemy.gd")
const ARCHES := {4:Vector2(851,448), 7:Vector2(460,448), 10:Vector2(262,448), 12:Vector2(464,448)}
const THEMES := [Color("#b8dd8a"), Color("#f6ae64"), Color("#96e7ff"), Color("#d499ee"), Color("#ebbd7f")]
const PLATFORMS := [
	[[0,4,7],[5,3,6],[9,3,4],[13,3,6],[17,3,5],[21,9,7]],
	[[0,5,7],[6,3,5],[10,3,6],[15,3,4],[19,11,7]],
	[[0,4,7],[6,3,6],[9,3,3],[14,3,5],[18,3,4],[22,8,7]],
	[[0,4,7],[5,2,5],[8,3,4],[12,3,6],[16,3,4],[20,10,7]]
]
const SPIRES := [[[6,6],[14,6]],[[11,6],[22,7]],[[7,6],[15,5],[24,7]],[[6,5],[13,6],[17,4],[22,7]]]
const SEALS := [Vector2(402,384), Vector2(696,256), Vector2(1160,320)]
const INNER_WIDTH := 1920
const TOWN := 4
var stage: Node2D
var player: CharacterBody2D
var index := -1
var active := -1
var return_spot: Vector2
var old_spawn: Vector2
var origin := 0
var guardian: Node2D
var room: Node2D
var points: Array[Node2D] = []
var gate: Node2D
var seals := {}
var visited := false
var data := GameManager.adventure

func _ready() -> void:
	stage = get_parent()
	player = stage.get_node("Player")
	index = data.DUNGEONS.find(stage.number)
	origin = stage.width + 2048
	if index >= 0:
		gate = point("Gate", ARCHES[stage.number], data.title(data.NAMES[index]), index)
	elif stage.number == 6:
		gate = point("Market", Vector2(450,448), GameManager.tx("Köz Çarşısı","Ember Market"), TOWN)
	set_process(false)

func point(id: String, spot: Vector2, words: String, theme: int, npc := -1) -> Node2D:
	var prop := AREA_ART.new()
	prop.name = "%s_%d" % [id, int(spot.x)]
	prop.kind = id
	prop.tint = THEMES[theme]
	prop.position = spot
	prop.caption = words
	prop.npc = npc
	if id in ["Gate","Market"]:
		add_child(prop)
	else:
		room.add_child(prop)
		points.append(prop)
	return prop

func interact(pressed: bool) -> bool:
	if active < 0:
		if not gate:
			return false
		var near: bool = gate.near(player.position, 43)
		if near and pressed:
			gate.mark()
			if index in data.state.cleared:
				GameManager.notice.emit(GameManager.tx("Bu sandığı zaten açtın.","You already opened this chest."))
			else:
				enter(TOWN if index < 0 else index)
			return true
		return false
	for prop in points:
		if not prop.visible or not prop.near(player.position, 65) or not pressed:
			continue
		prop.mark()
		match prop.kind:
			"Exit": leave()
			"NPC": stage.get_node("Journal").shop(prop.npc)
			"Seal":
				seals[prop.position.x] = true
				prop.hide()
				guardian.lose_hp(30.0)
				AudioManager.local(&"rune")
				if seals.size() < 3:
					GameManager.notice.emit(GameManager.tx("Kırılan mühür  %d / 3","Broken seals  %d / 3") % seals.size())
			"Chest":
				if is_instance_valid(guardian) and guardian.hp > 0:
					GameManager.notice.emit(GameManager.tx("Önce muhafızı yen.","Defeat the guardian first."))
				elif not index in data.state.cleared:
					stage.get_node("Journal").open_chest(prop,index)
		break
	return true

func enter(which: int) -> void:
	if active >= 0:
		return
	active = which
	player.in_market = which == TOWN
	return_spot = player.position
	old_spawn = player.spawn_position
	if gate:
		gate.hint.hide()
	room = AREA_ART.new()
	room.name = "Hall"
	room.kind = "Hall"
	room.tint = THEMES[active]
	room.theme = active
	room.position.x = origin
	room.z_index = -5
	add_child(room)
	var floor_map := TileMapLayer.new()
	floor_map.tile_set = preload("res://Assets/Cistern/tiles.tres")
	room.add_child(floor_map)
	var spans: Array = [[0,15,7]] if active == TOWN else PLATFORMS[active]
	for span in spans:
		for x in range(span[0],span[0]+span[1]):
			for y in range(span[2],11):
				floor_map.set_cell(Vector2i(x,y),0,Vector2i(x%4,0 if y==span[2] else 1))
	var size := 960 if active == TOWN else INNER_WIDTH
	place_player(Vector2(origin+120,446),origin,origin+size)
	player.spawn_position = player.position
	if not GameManager.in_spirit:
		point("Exit",Vector2(52,448),GameManager.tx("Geri dön","Return"),active)
	if active == TOWN:
		for i in 4:
			point("NPC",Vector2(214+205*i,448),data.title(data.NPCS[i]),TOWN,i)
		stage.get_node("HUD").message(GameManager.tx("Köz Çarşısı    E ile konuş. Soldaki kemerden dön.","Ember Market    E to talk. Return through the left arch."),4.0)
	else:
		build_dungeon()

func build_dungeon() -> void:
	for spike in SPIRES[index]:
		var thorn := preload("res://Scripts/Thorn.gd").new()
		thorn.position = Vector2(spike[0]*64+32,spike[1]*64)
		thorn.offset = spike[0]*0.35
		thorn.period = 3.2 - index*0.28
		room.add_child(thorn)
	if index == 2:
		var vine := preload("res://Scripts/Vine.gd").new()
		vine.position = Vector2(553,180)
		vine.length = 212
		room.add_child(vine)
	if GameManager.in_spirit:
		return
	point("Chest",Vector2(1840,448),GameManager.tx("Sandığı aç","Open chest"),index)
	if not visited:
		guardian = ENEMY.new()
		guardian.name = "VaultKeeper"
		guardian.boss = true
		guardian.vault = index
		guardian.patrol = 115
		guardian.position = Vector2(origin+1616,448)
		stage.add_child(guardian)
		visited = true
	if index == 0:
		for spot in SEALS:
			if not seals.has(spot.x):
				point("Seal",spot,GameManager.tx("Mührü kır","Break seal"),index)
	var mission := GameManager.tx("Üç mührü kır, muhafızı düşür.","Break three seals to fell the guardian.") if index == 0 else GameManager.tx("Muhafızı yen ve sandığı aç.","Defeat the guardian and open the chest.")
	stage.get_node("HUD").message(data.title(data.NAMES[index]) + "    " + mission,6.0)

func place_player(spot: Vector2, left: int, right: int) -> void:
	if not GameManager.in_spirit:
		stage.get_node("HUD").refresh()
	stage.set_meta("world_left",left)
	stage.set_meta("world_width",right)
	if GameManager.in_spirit:
		get_tree().current_scene.set_meta("world_left",left)
		get_tree().current_scene.set_meta("world_width",right)
	player.position = spot
	player.last_floor = spot
	player.velocity = Vector2.ZERO
	player.climbing = false
	player.jumps = player.max_jump_count
	player.immunity = 1.0
	var camera := player.get_node("Camera2D") as Camera2D
	camera.limit_right = right
	camera.limit_left = left
	camera.reset_smoothing()
	AudioManager.local(&"respawn",-15)
	for actor in stage.get_children():
		if actor is SPELL or actor.is_in_group("summons"):
			actor.queue_free()

func leave() -> void:
	active = -1
	player.in_market = false
	points.clear()
	room.hide()
	room.queue_free()
	place_player(return_spot,0,stage.width)
	player.spawn_position = old_spawn
	if gate and index in data.state.cleared:
		gate.tint = Color("#738381")
		gate.caption = GameManager.tx("Temizlendi","Cleared")
