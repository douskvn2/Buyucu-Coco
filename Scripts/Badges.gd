extends "res://Scripts/CisternUI.gd"

const SAVE_PATH := "user://collection.cfg"
# Turkish title, English title, Turkish goal, English goal and medal atlas index.
const BOOK := {
	"gate": ["İlk Eşik", "First Threshold", "İlk geçidi aç.", "Open the first gate.", 0],
	"clean": ["Çiziksiz", "Unscathed", "Bir bölümü hiç can kaybetmeden geç.", "Clear a stage without losing a heart.", 1],
	"pouch": ["Damlaya Damlaya", "One More Drop", "Kesene ilk fazla iksiri koy.", "Store your first spare potion.", 2],
	"note": ["Mira’nın İzinde", "In Mira’s Footsteps", "Ocağın yanındaki notu oku.", "Read the note by the forge.", 3],
	"forge": ["İlk Kıvılcım", "First Spark", "İlk asanı döv.", "Forge your first staff.", 4],
	"trio": ["Üç Element", "Three Elements", "Alev, buz ve toprakla atış yap.", "Fire with fire, ice and earth.", 5],
	"master": ["Usta İşi", "Masterwork", "Bir asayı III. seviyeye yükselt.", "Raise a staff to rank III.", 6],
	"skill": ["Mührü Çöz", "Break the Seal", "Ocakta bir Q yeteneği aç.", "Unlock a Q skill at the forge.", 7],
	"flame": ["Kor Yağmuru", "Ember Shower", "Macerada Alev Topu kullan.", "Cast Fireball in the campaign.", 8],
	"ice": ["Kış Nefesi", "Winter Breath", "Macerada Buz Hapsi kullan.", "Cast Frost Prison in the campaign.", 9],
	"roots": ["Kök Kardeşliği", "Kindred Roots", "Macerada İkiz Kök çağır.", "Summon Twin Roots in the campaign.", 10],
	"archer": ["Yayı Sustur", "Silence the Bow", "Bir iskelet okçuyu yen.", "Defeat a skeleton archer.", 11],
	"echo": ["Yankı Kesildi", "Silent Echo", "Yankı Odası’nın bekçisini yen.", "Defeat the Echo Chamber guardian.", 12],
	"guard": ["Son Nöbet", "Last Watch", "Yaralı nöbetçiyle konuş.", "Speak to the wounded guard.", 13],
	"valmor": ["Şafak", "Daybreak", "Valmor’u son evresinde yen.", "Defeat Valmor in his final phase.", 14],
}

@onready var medal_sheet: Texture2D = load("res://Assets/UI/achievement_medals.png")
var earned := {}
var tried_mask := 0
var mira_note_read := false
var lost_heart := false
var pending: Array[String] = []
var showing := false
var chime := AudioStreamPlayer.new()

func _ready() -> void:
	layer = 100
	var save := ConfigFile.new()
	if save.load(SAVE_PATH) == OK:
		for key in BOOK:
			if save.get_value("badges", key, false):
				earned[key] = true
		mira_note_read = bool(save.get_value("progress", "mira_note_read", false))
		tried_mask = int(save.get_value("progress", "staves", 0)) & 7
	chime.stream = load("res://Assets/Audio/badge_chime.wav")
	chime.volume_db = -15
	add_child(chime)

func persist() -> void:
	var save := ConfigFile.new()
	for key in earned:
		save.set_value("badges", key, true)
	save.set_value("progress", "staves", tried_mask)
	save.set_value("progress", "mira_note_read", mira_note_read)
	if save.save(SAVE_PATH) != OK:
		push_warning("Could not save collection progress.")

func read_mira_note() -> void:
	if mira_note_read:
		return
	mira_note_read = true
	if earned.has("note"):
		persist()
	else:
		award("note")

func record_shot(element: int) -> void:
	if element >= 3:
		return
	var bit := 1 << element
	if tried_mask & bit:
		return
	tried_mask |= bit
	if tried_mask == 7:
		award("trio")
	else:
		persist()

func award(key: String) -> void:
	if earned.has(key) or (GameManager.training_mode and key != "trio"):
		return
	earned[key] = true
	persist()
	pending.append(key)
	if not showing:
		show_next()

func emblem(key: String) -> Texture2D:
	var tile: int = BOOK[key][4]
	var medal := AtlasTexture.new()
	medal.atlas = medal_sheet
	medal.region = Rect2((tile % 5) * 40, floori(tile / 5.0) * 40, 40, 40)
	return medal

func show_next() -> void:
	showing = true
	while not pending.is_empty():
		var key: String = pending.pop_front()
		var row: Array = BOOK[key]
		var box := plate(self, Vector2.ZERO, Vector2(244, 56), Color("#14252c"))
		box.anchor_left = 1
		box.anchor_right = 1
		box.offset_left = -258
		box.offset_right = -14
		box.offset_top = 68
		box.offset_bottom = 124
		icon(box, emblem(key), Vector2(10, 9), Vector2(37, 37))
		caption(box, GameManager.tx("Rozet kazanıldı", "Badge earned"), Vector2(57, 4), 18, GOLD)
		bounded_caption(box, GameManager.tx(row[0], row[1]), Rect2(57, 23, 177, 31), 24, PAPER)
		box.modulate.a = 0
		chime.play()
		var anim := create_tween()
		anim.tween_property(box, "modulate:a", 1.0, 0.16)
		anim.tween_interval(2.3)
		anim.tween_property(box, "modulate:a", 0.0, 0.23)
		await anim.finished
		box.queue_free()
	showing = false
