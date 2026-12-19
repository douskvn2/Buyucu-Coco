extends "res://Scripts/CisternUI.gd"

const SHOTS := [
	preload("res://Assets/Cinematic/prologue_day.png"),preload("res://Assets/Cinematic/shot_02.png"),
	preload("res://Assets/Cinematic/prologue_wave.png"),preload("res://Assets/Cinematic/shot_04.png"),
	preload("res://Assets/Cinematic/shot_05.png"),preload("res://Assets/Cinematic/shot_06.png")]
const STORY := [
	["Işıkkemer","Sabahları güneş, bakır kubbenin camından geçer, kanalı altın rengine boyardı.\nCoco hangi saatte olduğunu köprünün suya düşen gölgesinden bilirdi."],
	["Tutulma","O sabah gölge öğleye varmadan kayboldu. Karanlık büyücü Valmor, asasıyla\nkubbenin altındaki cevheri yardı. Gün ışığını tacında topladı."],
	["İlk dalga","Çatlaktan sızan radyasyon su yollarına karıştı. Yeşil toz ilk köprüyü geçtiğinde\nçiçekçiler tezgâhlarını topluyordu. İkinci köprüye vardığında bütün çanlar çaldı."],
	["Revir","Şifacı Mira, hastaların bileklerine düşen yeşil izleri sayıyordu. Dün sabah yürüyerek\ngelen iki komşunun yatağı bugün boştu. Yeni hastalara yer açılmıştı."],
	["Mira’nın haritası","Mira, Coco’ya eski tahliye yolunu gösterdi. “Mor iksirleri geçitlerin dibine biz bıraktık.\nKilitlerini temizlerler. Fazlasını sakla. Rün taşlarını da altıncı geçitteki ocağa götür.”"],
	["İlk geçit","“Asanı orada döv. Valmor’un tacını kırarsan ışığı geri alırız.” Coco haritayı cebine\nkoydu. O sırada radyasyon dalgası rıhtımdaki ilk fenerin camına vurdu."]]
const STORY_EN := [
	["Lightarch","Every morning sunlight poured through the copper dome, turning the canal to gold.\nCoco could tell the hour by the bridge’s shadow across the water."],
	["Eclipse","That morning the shadow vanished before noon. The dark mage Valmor split the ore\nbeneath the dome with his staff and gathered the daylight into his crown."],
	["The First Wave","Radiation leaked from the rift into the waterways. When green dust crossed the first bridge,\nthe florists packed their stalls. By the second bridge, every bell was tolling."],
	["The Ward","Healer Mira counted the green marks creeping down her patients’ wrists. Two neighbors\nwho walked in yesterday had empty beds today—already made for the next."],
	["Mira’s Map","Mira showed Coco the old drainage route. “We left purple potions beside the gates\nto purge their seals. Save any extra, and carry rune stones to the sixth gate’s forge.”"],
	["The First Gate","“Forge your staff there. Shatter Valmor’s crown and we reclaim the dawn.” Coco tucked\nthe map away just as the green haze struck the first lantern on the pier."]]
const SECONDS := 10.0
var elapsed := 0.0
var page := -1
var reading := false
var leaving := false
var previous: TextureRect
var frame: TextureRect
var heading: Label
var copy: Label
var counter: Label
var pause_button: Button
var markers: Array[ColorRect] = []

func _ready() -> void:
	GameManager.reset_run()
	var matte := ColorRect.new()
	matte.color = Color("#101b24")
	add_child(matte)
	matte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var screen := Control.new()
	screen.clip_contents = true
	screen.size = Vector2(960,352)
	add_child(screen)
	previous = icon(screen,SHOTS[0],Vector2.ZERO,Vector2(986,370))
	frame = icon(screen,SHOTS[0],Vector2.ZERO,previous.size)
	previous.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	counter = caption(self,"",Vector2(32,361),18,GOLD)
	heading = caption(self,"",Vector2(30,382),34)
	copy = caption(self,"",Vector2(32,423),22)
	pause_button = action(self,"",Vector2(560,487),Vector2(221,36),toggle_pause)
	var skip := action(self,GameManager.tx("Atla   Esc","Skip   Esc"),Vector2(794,487),Vector2(137,36),begin)
	for button in [pause_button,skip]:
		button.focus_mode = Control.FOCUS_NONE
	for i in range(SHOTS.size()):
		var track := plate(self,Vector2(32+i*74,507),Vector2(65,3),Color("#34434b"))
		var fill := ColorRect.new()
		fill.color = MINT
		track.add_child(fill)
		markers.append(fill)
	update_frame()

func _process(delta: float) -> void:
	if reading or leaving:
		return
	elapsed += delta
	if elapsed >= SECONDS*SHOTS.size():
		begin()
	else:
		update_frame()

func update_frame() -> void:
	var index := mini(int(elapsed/SECONDS),SHOTS.size()-1)
	var local := fmod(elapsed,SECONDS)
	if page != index:
		previous.texture = SHOTS[maxi(0,index-1)]
		previous.position = frame.position
		page = index
		frame.texture = SHOTS[index]
		var lines: Array = STORY_EN if GameManager.lang == "en" else STORY
		heading.text = lines[index][0]
		copy.text = lines[index][1]
	counter.text = "%s    /    %02d – 06" % ["BÜYÜCÜ COCO",page+1]
	frame.modulate.a = 1.0 if index == 0 else clampf(local/0.8,0,1)
	var pan := local/SECONDS if index%2 == 0 else 1-local/SECONDS
	frame.position = Vector2(-24*pan,-7-pan*4)
	pause_button.text = GameManager.tx("Devam et   Boşluk","Resume   Space") if reading else GameManager.tx("Durdur   Boşluk","Pause   Space")
	for i in range(markers.size()):
		markers[i].size = Vector2(65*clampf(elapsed/SECONDS-i,0,1),3)

func toggle_pause() -> void:
	reading = not reading
	$Score.stream_paused = reading
	update_frame()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Jump"):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		begin()
		get_viewport().set_input_as_handled()

func begin() -> void:
	if leaving:
		return
	leaving = true
	get_tree().change_scene_to_file.call_deferred(GameManager.scene_path(1))
