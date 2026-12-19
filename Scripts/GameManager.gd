extends Node

signal changed
signal notice(message: String)
signal settings_changed

const SETTINGS_PATH := "user://settings.cfg"
const TITLES := ["Fener Rıhtımı", "Bakır Kemerler", "Çöken Bent", "Asma Bahçeler", "Diken Bacaları", "Rün Ocağı", "Kemik Nöbeti", "Yankı Odası", "Okçu Mazgalları", "Kök Kuyuları", "Karantina Avlusu", "Cam Seralar", "Sessiz Tabya", "Tutulma Kulesi"]
const TITLES_EN := ["Lantern Pier", "Copper Arches", "Broken Weir", "Hanging Gardens", "Thorn Chimneys", "Rune Forge", "Bone Watch", "Echo Chamber", "Archer Battlements", "Root Wells", "Quarantine Courtyard", "Glass Conservatories", "Silent Bastion", "Eclipse Tower"]
const QUOTAS := [5, 7, 8, 9, 10, 10, 11, 8, 10, 11, 12, 12, 13, 12]
const ELEMENTS := ["Alev", "Buz", "Toprak", "Fırtına"]
const ELEMENTS_EN := ["Fire", "Ice", "Earth", "Storm"]
const SKILLS := ["Alev Topu", "Buz Hapsi", "İkiz Kök", "Hortum"]
const SKILLS_EN := ["Fireball", "Frost Prison", "Twin Roots", "Tornado"]
const COLORS := [Color("#ff9f76"), Color("#9ce0ef"), Color("#cec080"), Color("#cbdde6")]
const COOLDOWNS := [8.0, 8.0, 16.0, 10.0]
const UPGRADE_COSTS := [3, 6, 9]
const FORGE_COST := 5
const SWITCH_COST := 10
const SKILL_STONES := 2
const SKILL_POTIONS := 4
const BOON_STONES := 10
const BOON_POTIONS := 10
const SHIELD_COOLDOWN := 8.0
const SHIELD_DURATION := 2.5
const DOG_MAX_HITS := 3
const DOG_RESPAWN := 9.0
@onready var staff_textures: Array[Texture2D] = [
	load("res://Assets/Cistern/staff_fire.png"), load("res://Assets/Cistern/staff_ice.png"), load("res://Assets/Cistern/staff_earth.png"), load("res://Assets/Cistern/staff_storm.png")
]

const ADVENTURE := preload("res://Scripts/Adventure.gd")
var adventure := ADVENTURE.new()
var level := 1
var max_lives := 3
var lives := 3
var potions := 0
var reserve := 0
var stones := 0
var element := -1
var ranks: Array[int] = [0, 0, 0, 0]
var unlocked: Array[bool] = [false, false, false, false]
var remaining: Array[float] = [0.0, 0.0, 0.0, 0.0]
var boon := -1
var shield_active := 0.0
var shield_remaining := 0.0
var dog_hp := DOG_MAX_HITS
var dog_respawn := 0.0
var rank_value: int:
	get: return ranks[element] if element >= 0 else 0
var enemies := 0
var busy := false
var modal := false
var lang := "tr"
var master_volume := 1.0
var training_mode := false
var invincible := false # Current story run only, never saved to settings.
var checkpoint := {}
var in_spirit := false
var used_markers := {}

func _ready() -> void:
	load_settings()

func tx(tr_str: String, en_str: String) -> String:
	return en_str if lang == "en" else tr_str

func stage_title(idx: int) -> String:
	return TITLES_EN[idx] if lang == "en" else TITLES[idx]

func element_name(idx: int) -> String:
	return ELEMENTS_EN[idx] if lang == "en" else ELEMENTS[idx]

func skill_name(idx: int) -> String:
	return SKILLS_EN[idx] if lang == "en" else SKILLS[idx]

func apply_volume() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, master_volume <= 0.005)
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))

func set_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	apply_volume()
	save_settings()
	settings_changed.emit()

func set_language(code: String) -> void:
	lang = "en" if code == "en" else "tr"
	save_settings()
	settings_changed.emit()
	changed.emit()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("game", "lang", lang)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		master_volume = clampf(float(cfg.get_value("audio", "master_volume", 1.0)), 0.0, 1.0)
		lang = "en" if str(cfg.get_value("game", "lang", "tr")) == "en" else "tr"
	apply_volume()

func enter_training() -> void:
	training_mode = true
	busy = false
	modal = false
	max_lives = 3
	lives = 3
	boon = -1
	shield_active = 0.0
	shield_remaining = 0.0
	ranks.fill(3)
	unlocked.fill(true)
	remaining.fill(0.0)
	element = 0
	changed.emit()

func equip_training_staff(choice: int, rank := -1) -> void:
	if choice < 0 or choice >= ELEMENTS.size():
		return
	AudioManager.local(&"forge")
	element = choice
	if rank >= 0:
		ranks.fill(clampi(rank, 0, 3))
	unlocked.fill(true)
	remaining.fill(0.0)
	changed.emit()

func set_training_rank(rank: int) -> void:
	AudioManager.local(&"forge")
	ranks.fill(clampi(rank, 0, 3))
	unlocked.fill(true)
	remaining.fill(0.0)
	changed.emit()

func leave_training() -> void:
	training_mode = false
	reset_run()

func _physics_process(delta: float) -> void:
	if not busy and not modal:
		for i in range(remaining.size()):
			remaining[i] = maxf(0.0,remaining[i]-delta)
		shield_active = maxf(0.0,shield_active-delta)
		shield_remaining = maxf(0.0,shield_remaining-delta)

func start_stage(number: int) -> void:
	if number == 7 and checkpoint.is_empty() and not training_mode:
		checkpoint = {"stones": stones, "reserve": reserve, "element": element,
			"adventure": adventure.state.duplicate(true), "ranks": ranks.duplicate(), "unlocked": unlocked.duplicate()}
	level = number
	Badges.lost_heart = false
	potions = 0
	enemies = 0
	busy = false
	modal = false
	shield_active = 0.0
	changed.emit()

func retry_after_defeat() -> int:
	var saved := checkpoint
	var previous_markers := used_markers.duplicate()
	reset_run()
	if saved.is_empty():
		return 1
	adventure.state = saved.adventure.duplicate(true)
	if adventure.state.talents[1] == 3:
		max_lives += 1
	stones = saved.stones
	reserve = saved.reserve
	element = saved.element
	ranks.assign(saved.ranks)
	unlocked.assign(saved.unlocked)
	checkpoint = saved
	used_markers = previous_markers
	start_stage(7)
	return 7

func reset_run() -> void:
	invincible = false
	adventure = ADVENTURE.new()
	in_spirit = false
	checkpoint = {}
	used_markers.clear()
	training_mode = false
	max_lives = 3
	lives = 3
	stones = 0
	reserve = 0
	element = -1
	ranks.fill(0)
	unlocked.fill(false)
	remaining.fill(0.0)
	boon = -1
	shield_active = 0.0
	shield_remaining = 0.0
	dog_hp = DOG_MAX_HITS
	dog_respawn = 0.0
	start_stage(1)

func collect(is_stone: bool) -> void:
	if in_spirit or busy or modal:
		return
	if is_stone:
		stones += 1
	elif potions >= QUOTAS[level-1]:
		reserve += 1
		Badges.award("pouch")
		if reserve == 1:
			notice.emit(tx("Fazla iksir kesende. Ocakta yetenek için harcayabilirsin.", "Extra potion stored in pouch. Spend it at the forge to unlock skills."))
	else:
		potions += 1
		if potions == QUOTAS[level-1]:
			notice.emit(tx("Geçit hazır. Bundan sonraki iksirler kesene girecek.", "Gate ready. Extra potions will now go to your pouch."))
	changed.emit()

func staff_cost() -> int:
	return FORGE_COST if element < 0 else SWITCH_COST

func bind_staff(choice: int) -> void:
	if choice == element or choice < 0 or choice >= ELEMENTS.size() or stones < staff_cost():
		return
	AudioManager.local(&"forge")
	if element < 0:
		Badges.award("forge")
	stones -= staff_cost()
	element = choice
	changed.emit()

# Direct hit before equipment bonuses, excluding burn and Q effects.
func staff_hit(id: int, rank: int) -> int:
	return [12,11,20,13][id] + [3,3,5,3][id] * rank

func fusion_cost() -> int:
	return UPGRADE_COSTS[rank_value] if rank_value < UPGRADE_COSTS.size() else 0

func combine() -> void:
	if element < 0 or rank_value >= UPGRADE_COSTS.size() or stones < fusion_cost():
		return
	AudioManager.local(&"forge")
	stones -= fusion_cost()
	ranks[element] += 1
	if rank_value == 3:
		Badges.award("master")
	changed.emit()

func can_unlock() -> bool:
	return element >= 0 and not unlocked[element] and stones >= SKILL_STONES and reserve >= SKILL_POTIONS

func unlock_skill() -> void:
	if can_unlock():
		AudioManager.local(&"forge")
		stones -= SKILL_STONES
		reserve -= SKILL_POTIONS
		unlocked[element] = true
		Badges.award("skill")
		changed.emit()

func skill_delay(id: int) -> float:
	return COOLDOWNS[id] * (1.0 - adventure.bonus("haste"))

func begin_skill() -> bool:
	if busy or modal or element < 0 or not unlocked[element] or remaining[element] > 0:
		return false
	remaining[element] = skill_delay(element)
	if element < 3:
		Badges.award(["flame", "ice", "roots"][element])
	return true

func can_buy_boon() -> bool:
	return boon < 0 and stones >= BOON_STONES and reserve >= BOON_POTIONS

func choose_boon(choice: int) -> bool:
	if boon >= 0 or choice < 0 or choice > 2 or stones < BOON_STONES or reserve < BOON_POTIONS:
		return false
	AudioManager.local(&"forge")
	stones -= BOON_STONES
	reserve -= BOON_POTIONS
	boon = choice
	match choice:
		0:
			if lives < max_lives:
				lives += 1
			else:
				max_lives += 1
				lives = max_lives
		1:
			shield_active = 0.0
			shield_remaining = 0.0
		2:
			dog_hp = DOG_MAX_HITS
			dog_respawn = 0.0
	changed.emit()
	return true

func begin_shield() -> bool:
	if busy or modal or boon != 1 or shield_remaining > 0.0 or shield_active > 0.0:
		return false
	shield_active = SHIELD_DURATION
	shield_remaining = SHIELD_COOLDOWN
	return true

func scene_path(number: int) -> String:
	return "res://Scenes/Levels/Level_%02d.tscn" % number

func enter_gate() -> void:
	if in_spirit or busy or modal:
		return
	var missing: int = QUOTAS[level-1] - potions
	if missing > 0:
		notice.emit(tx("Geçit mühürlü. %d iksir daha bul.", "Gate sealed. Find %d more potions.") % missing)
		return
	if level >= 6 and element < 0:
		notice.emit(tx("Rün ocağına 5 taş götür ve asanı döv.", "Bring 5 rune stones to the forge and craft your staff."))
		return
	if enemies > 0:
		notice.emit(tx("Geçit mühürlü. Kalan düşman: %d", "Gate sealed. Enemies remaining: %d") % enemies)
		return
	busy = true
	AudioManager.local(&"level_complete",-7.0)
	if level == 1:
		Badges.award("gate")
	if not Badges.lost_heart:
		Badges.award("clean")
	adventure.earn(22)
	potions -= QUOTAS[level-1]
	changed.emit()
	if level == TITLES.size():
		get_tree().call_group("chapter_ui","show_ending")
	else:
		SceneTransition.load_scene(load(scene_path(level+1)))
