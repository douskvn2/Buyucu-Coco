extends "res://Scripts/CisternUI.gd"

const HELP := [
	"A / D veya ← →   Yürü       Boşluk   Zıpla, havada tekrar bas",
	"Yüksek kemerlere art arda sıçra. Yeşil taşları rün ocağı için sakla.",
	"Çöken bendin iki rotası var. İksirleri ararken aşağıdaki dikenleri kolla.",
	"Yeşil sarmaşığa yaklaş. W / S veya ↑ ↓ ile tırman, Boşluk ile ayrıl.",
	"Diken yatağı parlayınca bekle. Sarmaşık geri çekilince geç.",
	"Ocakta bir rün seç. Aynı tür rünleri birleştirerek asanı güçlendir.",
	"J veya sol tık ile baktığın yöne büyü at. Geçidi iki iskelet koruyor.",
	"Büyücünün yankısını dağıt. Asası parlayınca atış yönü sabitlenir.",
	"Okçu kirişini gerdiğinde nişan çizgisinden çık. Mazgalların arası siper.",
	"Kuyularda önce dikenlerin ritmini izle. Üst geçitlerden okçulara yaklaş.",
	"Avludaki nöbetçiler birlikte devriye geziyor. Q yeteneğini burada dene.",
	"Cam seralarda üst yol taşlarla dolu. Alt yolda diken yatakları daha sık.",
	"Tabyaya iki koldan ateş geliyor. Bir sahanlığı temizleyip diğerine geç.",
	"Valmor’u kuleden düşür ve arıtıcıyı aç. Tacı çatlayınca daha sık ateş eder."]
const HELP_EN := [
	"A / D or ← →   Move       Space   Jump, press again mid-air",
	"Chain jumps up the high arches. Save green stones for the rune forge.",
	"The broken weir has two routes. Watch the thorns below as you gather potions.",
	"Step up to a green vine. Climb with W / S or ↑ ↓, release with Space.",
	"Wait when the thorn bed glows. Cross once the thorns retract.",
	"Choose a rune at the forge. Merge matching runes to strengthen your staff.",
	"Cast with J or left click in your facing direction. Two skeletons guard the gate.",
	"Disperse the mage’s echo. When his staff glows, his firing line is locked.",
	"Step out of the archer’s aim line as he draws. Use the battlements for cover.",
	"Study the thorns’ rhythm in the wells first. Approach archers from above.",
	"The courtyard guards patrol together. Try your Q active skill here.",
	"The upper path through the glasshouses holds rune stones; thorns line the lower.",
	"Fire comes from both flanks of the bastion. Clear one landing, then cross.",
	"Drive Valmor from the tower and activate the purifier. His cracked crown fires faster."]
const SOLDIER_PORTRAIT := preload("res://Assets/Cistern/soldier_portrait.png")
const COCO_PORTRAIT := preload("res://Assets/Cistern/coco_portrait.png")
const SOLDIER_DIALOGUE := [
	["YARALI NÖBETÇİ", "soldier", "Dur, büyücü... İleriye tek başına yürüme.\nKuleyi geri almak için üç bölük çıktık; geriye yalnızca ben inebildim."],
	["COCO", "coco", "Valmor yukarıda mı? Tacını kırmadan Işıkkemer’e sabah gelmeyecek.\nNe kadar güçlü olursa olsun, artık geri dönemem."],
	["YARALI NÖBETÇİ", "soldier", "Sandığın gibi değil... Onu öldürdüğümü sandığım an tacı çatladı.\nİkinci mührü kırıldığında hiddetleniyor — asıl kudreti o zaman uyanıyor."],
	["YARALI NÖBETÇİ", "soldier", "Hiddetlenince büyüleri üç koldan yağıyor, yerden enerji sütunları fışkırtıyor.\nKaçarsan gölgeden önüne ışınlanıyor... ve yerden iskelet okçuları kaldırıyor."],
	["YARALI NÖBETÇİ", "soldier", "Tek bir yerde durma, gözünü zeminden ayırma. O gerçekten çok güçlü.\nRünlerin ve iksirlerin hazırsa son hazırlığını yap... Yolun açık olsun, Coco."]
]
const SOLDIER_DIALOGUE_EN := [
	["WOUNDED GUARD", "soldier", "Wait, mage... Don’t walk ahead alone.\nThree companies climbed to retake the tower; I’m the only one who made it back down."],
	["COCO", "coco", "Is Valmor up there? Dawn won’t return to Lightarch until his crown shatters.\nNo matter how strong he is, I can’t turn back now."],
	["WOUNDED GUARD", "soldier", "It’s not what you think... The moment I thought I’d slain him, his crown cracked.\nWhen his second seal breaks, he goes berserk — that’s when his true power wakes."],
	["WOUNDED GUARD", "soldier", "Enraged, he fires triple volleys and erupts arcane pillars from the floor.\nTry to flee and he blinks right ahead of you... while raising skeleton archers below."],
	["WOUNDED GUARD", "soldier", "Never stand still, and keep your eyes on the ground. He is terrifyingly strong.\nIf your runes and potions are ready, make your final preparation... Good luck, Coco."]
]
const CHILD_DIALOGUE := [
	["ÇOCUK", "child", "Şu feneri görüyor musun? Kemerin gölgesi dibine değince annem beni öğle yemeğine çağırırdı. Bugün bekledim, bekledim…"],
	["COCO", "coco", "Gölgelerin hepsi birbirine karıştı. Burada tek başına bekleme. Evin yakın mı?"],
	["ÇOCUK", "child", "Solda, feneri geçince. Pencereden bizim evin ışığını görüyorum. Ya sen yolu bulamazsan?"],
	["COCO", "coco", "Sen eve varınca pencereye bir mum koy. Dönüşte ben de senin ışığını görürüm."],
	["ÇOCUK", "child", "İki tane koyarım! Bizim pencereyi hemen tanırsın."]
]
const CHILD_DIALOGUE_EN := [
	["CHILD", "child", "See that lantern? When the arch’s shadow touched its foot, Mum would call me in for lunch. I waited and waited today…"],
	["COCO", "coco", "All the shadows have run together. It’s dangerous to wait here alone. Is your home close?"],
	["CHILD", "child", "Left, past the lantern. I can see our window. What if you lose your way?"],
	["COCO", "coco", "When you get home, put a candle in the window. I’ll look for your light on my way back."],
	["CHILD", "child", "I’ll put two there! Then you’ll know which window is ours."]
]
const CHILD_PORTRAIT := preload("res://Assets/Cistern/arch_child_portrait.png")
var dialogue: Array
var dialogue_finished: Callable
var hud_bar: Panel
var skill_slot: Control
var boon_slot: Control
var title: Label
var life_bars: Array[TextureRect] = []
var potion: Label
var reserve: Label
var stone: Label
var equipped: Label
var toast: Panel
var toast_label: Label
var ttl := 0.0
var sheet: Control
var door_label: Label
var cinematic_active := false
var cinematic_index := 0
var cinematic_chars := 0.0
var cinematic_t := 0.0
var cine_top: Panel
var cine_bottom: Panel
var cine_portrait: TextureRect
var cine_speaker: Label
var cine_text: Label
var cine_counter: Label
var cine_hint: Label
var cine_pips: Array[ColorRect] = []

func _ready() -> void:
	layer = 8
	add_to_group("chapter_ui")
	hud_bar = plate(self,Vector2(16,12),Vector2(928,50),Color("#13232cf3"))
	title = caption(hud_bar,"",Vector2(15,8),28)
	for i in range(5):
		life_bars.append(icon(hud_bar,preload("res://Assets/Cistern/heart.png"),Vector2(260+i*23,15),Vector2(21,18)))
	icon(hud_bar,preload("res://Assets/platformPack_item008.png"),Vector2(380,7),Vector2(30,34))
	potion = caption(hud_bar,"",Vector2(414,12),22)
	reserve = caption(hud_bar,"",Vector2(512,13),20,GOLD)
	icon(hud_bar,preload("res://Assets/Cistern/rune.png"),Vector2(640,11),Vector2(21,26))
	stone = caption(hud_bar,"",Vector2(669,10),25)
	equipped = caption(hud_bar,"",Vector2(755,13),21,MINT)
	skill_slot = preload("res://Scripts/SkillSlot.gd").new()
	skill_slot.position = Vector2(16,446)
	add_child(skill_slot)
	boon_slot = preload("res://Scripts/BoonSlot.gd").new()
	boon_slot.position = Vector2(888,446)
	add_child(boon_slot)
	toast = plate(self,Vector2(92,476),Vector2(776,42))
	toast_label = caption(toast,"",Vector2.ZERO,22)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.size = toast.size
	door_label = caption(get_parent().get_node("LevelFinishDoor"),"",Vector2(-115,-119),21)
	door_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	door_label.size.x = 230
	door_label.add_theme_color_override("font_outline_color",INK)
	door_label.add_theme_constant_override("outline_size",5)
	GameManager.changed.connect(refresh)
	GameManager.notice.connect(message)
	call_deferred("stage_help")

func stage_help() -> void:
	refresh()
	var hints: Array = HELP_EN if GameManager.lang == "en" else HELP
	if GameManager.level == 6:
		message(GameManager.tx("Önce Mira’nın notunu oku. Ocağın sağındaki kemer Köz Çarşısı’na açılır.","Read Mira’s note. The arch right of the forge leads to the Ember Market."), 7.0)
	elif GameManager.level == 7:
		message(GameManager.tx("Ruh Anıtı uyandı. Ölünce anıtta doğabilir ya da bedenini arayabilirsin.", "Soul Stone awakened. On death, return here or seek your body."), 6.0)
	else:
		message(hints[GameManager.level-1],8.0)

func refresh() -> void:
	var i := GameManager.level-1
	var areas = get_parent().areas
	if areas.active == areas.TOWN:
		title.text = GameManager.tx("Köz Çarşısı","Ember Market")
	elif areas.active >= 0:
		title.text = GameManager.adventure.title(GameManager.adventure.NAMES[areas.active])
	else:
		title.text = "%02d   %s" % [i+1,GameManager.stage_title(i)]
	for h in range(life_bars.size()):
		life_bars[h].visible = h < GameManager.max_lives
		life_bars[h].modulate = Color.WHITE if h < GameManager.lives else Color("#414652")
	potion.text = "%d / %d" % [GameManager.potions,GameManager.QUOTAS[i]]
	reserve.text = GameManager.tx("Kese  %d","Pouch  %d") % GameManager.reserve
	stone.text = "× %d" % GameManager.stones
	var base_lbl := GameManager.tx("Temel","Base")
	equipped.text = GameManager.tx("Asa   —","Staff  —") if GameManager.element < 0 else "%s    %s" % [GameManager.element_name(GameManager.element),[base_lbl,"I","II","III"][GameManager.rank_value]]
	var needed := maxi(0,GameManager.QUOTAS[i] - GameManager.potions)
	door_label.text = GameManager.tx("%d iksir eksik","%d potions left") % needed if needed else (GameManager.tx("Muhafız mührü","Guardian seal") if GameManager.enemies > 0 else GameManager.tx("Geçit hazır","Gate open"))

func message(words: String, duration := 3.2) -> void:
	toast_label.text = words
	toast.visible = true
	ttl = duration

func _process(delta: float) -> void:
	if not GameManager.modal:
		ttl -= delta
	toast.visible = ttl > 0 and sheet == null
	if cinematic_active and is_instance_valid(sheet):
		cinematic_t = minf(1.0, cinematic_t + delta * 4.5)
		var ease_t := 1.0 - pow(1.0 - cinematic_t, 3.0)
		cine_top.position.y = lerpf(-58.0, 0.0, ease_t)
		cine_bottom.position.y = lerpf(540.0, 366.0, ease_t)
		var full_len := cine_text.text.length()
		if cine_text.visible_characters < full_len:
			cinematic_chars += delta * 54.0
			cine_text.visible_characters = mini(full_len, int(cinematic_chars))
			cine_hint.text = GameManager.tx("[Boşluk] Tamamla", "[Space] Complete")
			cine_hint.modulate = Color(0.89, 0.72, 0.47, 0.75)
		else:
			var last_line := cinematic_index >= dialogue.size() - 1
			cine_hint.text = GameManager.tx("[Boşluk] Konuşmayı bitir", "[Space] Finish") if last_line else GameManager.tx("[Boşluk] Devam et", "[Space] Continue")
			cine_hint.modulate = Color(0.96, 0.85, 0.60, 0.65 + 0.35 * absf(sin(Time.get_ticks_msec() * 0.005)))

func _input(event: InputEvent) -> void:
	if not cinematic_active:
		return
	if event.is_action_pressed("Jump") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		advance_cinematic()
	elif event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		end_dialogue()

func set_hud_visible(show_hud: bool) -> void:
	if is_instance_valid(hud_bar):
		hud_bar.visible = show_hud
	if is_instance_valid(skill_slot):
		skill_slot.modulate.a = 1.0 if show_hud else 0.0
	if is_instance_valid(boon_slot):
		boon_slot.modulate.a = 1.0 if show_hud else 0.0

func close_sheet() -> void:
	cinematic_active = false
	set_hud_visible(true)
	if is_instance_valid(sheet):
		sheet.hide()
		sheet.queue_free()
	sheet = null
	GameManager.modal = false

func open_mira_note() -> void:
	close_sheet()
	GameManager.modal = true
	sheet = veil()
	var paper := centered(sheet, Vector2(720, 448))
	paper.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var scroll := icon(paper, preload("res://Assets/UI/mira_parchment.png"), Vector2.ZERO, paper.size)
	scroll.stretch_mode = TextureRect.STRETCH_SCALE
	var ink := Color("#392c28")
	var sienna := Color("#71492e")
	bounded_caption(paper, GameManager.tx("RÜN OCAĞI", "RUNE FORGE"), Rect2(80, 80, 550, 22), 18, sienna)
	bounded_caption(paper, GameManager.tx("Mira’nın notu", "Mira’s note"), Rect2(78, 103, 558, 41), 34, ink)
	bounded_caption(paper, GameManager.tx(
		"Coco, beş rün taşını ocağa bırak ve bir element seç. Alev yakar, buz yavaşlatır, toprak ağır vurur, fırtına geri iter.\n\nAsanı güçlendirmek için sırayla üç, altı ve dokuz taş gerekir. Kapıdan artan dört iksiri sakla. İki rünle birlikte asanın özel gücünü uyandırırlar.",
		"Coco, place five rune stones in the forge and choose an element. Fire burns, ice slows, earth strikes hard, and storm pushes back.\n\nTo strengthen your staff, bring three stones, then six, then nine. Keep four spare potions from the gates. With two more runes they awaken your staff’s special power."
	), Rect2(80, 156, 560, 168), 22, ink)
	bounded_caption(paper, "— Mira", Rect2(103, 336, 175, 34), 24, Color("#345746"))
	action(paper, GameManager.tx("Notu katla", "Fold note"), Vector2(475, 329), Vector2(158, 39), close_sheet).grab_focus()
	Badges.read_mira_note()

func open_forge() -> void:
	close_sheet()
	GameManager.modal = true
	sheet = veil()
	var p := centered(sheet,Vector2(824,400))
	caption(p,GameManager.tx("RÜN OCAĞI","RUNE FORGE"),Vector2(24,14),18,GOLD)
	var e := GameManager.element
	var owned := e>=0
	var title_text := GameManager.tx("%s asası","%s Staff") % GameManager.element_name(e) if owned else GameManager.tx("İlk asanı döv","Forge your first staff")
	caption(p,title_text,Vector2(23,33),37)
	caption(p,GameManager.tx("%d rün taşı   /   %d kese iksiri","%d runes   /   %d pouch potions") % [GameManager.stones,GameManager.reserve],Vector2(490,27),23,MINT)
	var cost := GameManager.staff_cost()
	caption(p,(GameManager.tx("Asa değişimi","Switch staff") if owned else GameManager.tx("Asa yapımı","Craft staff"))+GameManager.tx(" için %d rün taşı gerekir."," costs %d rune stones.") % cost,Vector2(24,86),21,GOLD)
	for i in GameManager.ELEMENTS.size():
		var x := 20+i*198
		icon(p,GameManager.staff_textures[i],Vector2(x,115),Vector2(34,66))
		var button := action(p,GameManager.element_name(i)+(GameManager.tx(" (Kuşanıldı)"," (Equipped)") if i==e else ""),Vector2(x+34,128),Vector2(163,42),bind_element.bind(i))
		button.add_theme_font_size_override("font_size", 19)
		button.disabled = i==e or GameManager.stones<cost
	var leave := action(p,GameManager.tx("Ocaktan ayrıl","Leave forge"),Vector2(602,337),Vector2(194,43),finish_forge)
	leave.grab_focus()
	if GameManager.level >= 6:
		action(p,GameManager.tx("Çarşı","Market"), Vector2(650,280),Vector2(146,42),visit_market)
	if GameManager.level == 14:
		var boon_btn_text := GameManager.tx("Son hazırlık    Seçildi","Final prep    Chosen") if GameManager.boon >= 0 else GameManager.tx("Son hazırlık    3 seçenek","Final prep    3 choices")
		action(p,boon_btn_text,Vector2(336,337),Vector2(252,43),open_boon_choice)
	if not owned:
		caption(p,GameManager.tx("Alev yakar, buz yavaşlatır, toprak ağır vurur, fırtına geri iter.","Fire burns, ice slows, earth strikes hard, storm pushes back."),Vector2(24,218),23)
		caption(p,GameManager.tx("Taşın eksikse geçitteki yeşil rünleri toplayıp E ile ocağa dön.","Need more stones? Collect green runes and press E at the forge."),Vector2(24,255),22,MINT)
		return
	var rank := GameManager.rank_value
	var abilities := [
		GameManager.tx("Alan hasarı ve 3 sn yanma","Area damage and 3s burn"),
		GameManager.tx("%.2f sn dondurur","Freezes for %.2fs") % (1.25+rank*0.25),
		GameManager.tx("6 sn boyunca iki dost kök","Two allied roots for 6s"),
		GameManager.tx("%.2f sn havaya kaldırır","Lifts for %.2fs") % (0.50+rank*0.25)
	]
	var damage := GameManager.tx("Seviye %d/3     Temel vuruş hasarı %d","Rank %d/3     Base hit damage %d") % [rank,GameManager.staff_hit(e,rank)]
	if rank < 3:
		damage += GameManager.tx("     Yükseltince %d","     After upgrade %d") % GameManager.staff_hit(e,rank+1)
	bounded_caption(p,damage,Rect2(24,192,772,32),24,MINT)
	var description := "[Q] " + GameManager.skill_name(e) + "    " + str(abilities[e]) + GameManager.tx("    Bekleme %.2f sn","    Cooldown %.2fs") % GameManager.skill_delay(e)
	if GameManager.lang == "tr": description = description.replace(".",",")
	bounded_caption(p,description,Rect2(24,233,772,34),22,PAPER)
	var upgrade_text := GameManager.tx("En yüksek seviye","Max rank") if rank==3 else GameManager.tx("Yükselt (%d rün)","Upgrade (%d runes)") % GameManager.fusion_cost()
	var upgrade := action(p,upgrade_text,Vector2(24,280),Vector2(213,42),merge_runes)
	upgrade.disabled = GameManager.rank_value>=3 or GameManager.stones<GameManager.fusion_cost()
	var skill_text := GameManager.tx("Q yeteneği açık","Q skill unlocked") if GameManager.unlocked[e] else GameManager.tx("Q aç (%d rün + %d kese iksiri)","Unlock Q (%d runes + %d potions)") % [GameManager.SKILL_STONES,GameManager.SKILL_POTIONS]
	var skill := action(p,skill_text,Vector2(250,280),Vector2(377,42),unlock_ability)
	skill.disabled = not GameManager.can_unlock()
	var forge_note := GameManager.tx("Yükseltmeler asada saklanır.","Upgrades stay saved per staff.") if GameManager.level == 14 else GameManager.tx("Yükseltmeler ve açılan yetenek asada saklanır.","Upgrades and unlocked skills stay saved per staff.")
	caption(p,forge_note,Vector2(24,347),19,MINT)

func bind_element(choice: int) -> void:
	GameManager.bind_staff(choice)
	open_forge()

func merge_runes() -> void:
	GameManager.combine()
	open_forge()

func unlock_ability() -> void:
	GameManager.unlock_skill()
	open_forge()

func visit_market() -> void:
	close_sheet()
	get_parent().areas.enter(4)

func finish_forge() -> void:
	close_sheet()
	message(GameManager.tx("J / Sol tık   Büyü     Q   Aktif yetenek     E   Rün ocağı","J / Left Click   Cast     Q   Active skill     E   Rune forge"),4.0)

func open_boon_choice() -> void:
	close_sheet()
	GameManager.modal = true
	sheet = veil()
	var p := centered(sheet,Vector2(844,414))
	caption(p,GameManager.tx("TUTULMA KULESİ    SON HAZIRLIK","ECLIPSE TOWER    FINAL PREPARATION"),Vector2(24,14),18,GOLD)
	caption(p,GameManager.tx("Valmor öncesi bir destek seç","Choose a blessing before Valmor"),Vector2(23,32),36)
	caption(p,GameManager.tx("%d rün   /   %d kese iksiri","%d runes   /   %d pouch potions") % [GameManager.stones,GameManager.reserve],Vector2(526,26),23,MINT)
	caption(p,GameManager.tx("Bedel: 10 rün + 10 kese iksiri    Yalnızca 1 tanesi seçilebilir","Cost: 10 runes + 10 pouch potions    Only 1 can be chosen"),Vector2(24,78),21,GOLD)
	var heart_desc := GameManager.tx("Eksik 1 canını hemen\ndoldurur (%d -> %d).","Restores 1 missing heart\nimmediately (%d -> %d).") % [GameManager.lives, GameManager.lives + 1] if GameManager.lives < GameManager.max_lives else GameManager.tx("Canların tam dolu:\nazami canın 1 artar.","Hearts are full:\ngain one extra heart.")
	var cards := [
		{
			"title": GameManager.tx("Ekstra Can","Extra Heart"),
			"icon": preload("res://Assets/Cistern/boon_heart.png"),
			"desc": heart_desc,
			"tag": GameManager.tx("Kalıcı can takviyesi","Permanent vitality")
		},
		{
			"title": GameManager.tx("Rün Kalkanı","Rune Shield"),
			"icon": preload("res://Assets/Cistern/boon_shield.png"),
			"desc": GameManager.tx("F tuşuyla 2.5 sn hasar\nemen kalkan açar.\n8 sn bekleme süresi.","Press F for a 2.5s\nshield that absorbs hits.\n8s cooldown."),
			"tag": GameManager.tx("Aktif savunma    F","Active defense    F")
		},
		{
			"title": GameManager.tx("Sarnıç Tazısı","Cistern Hound"),
			"icon": preload("res://Assets/Cistern/boon_dog.png"),
			"desc": GameManager.tx("Yanında savaşır, okçuları\navlar. %d darbede düşer,\n9 sn sonra yeniden doğar.","Fights beside you & hunts\narchers. Takes %d hits,\nrevives after 9s.") % GameManager.DOG_MAX_HITS,
			"tag": GameManager.tx("Savaş yoldaşı","Battle companion")
		}
	]
	for i in range(3):
		var c: Dictionary = cards[i]
		var chosen := GameManager.boon == i
		var locked := GameManager.boon >= 0 and not chosen
		var card_bg := Color("#1c323a") if chosen else (Color("#121b22") if locked else Color("#152530"))
		var card := plate(p,Vector2(24 + i * 270, 114),Vector2(256, 222),card_bg)
		if chosen:
			var st := card.get_theme_stylebox("panel") as StyleBoxFlat
			if st:
				st.border_color = GOLD
				st.set_border_width_all(2)
		var card_icon_tex: Texture2D = c["icon"]
		var card_icon := icon(card,card_icon_tex,Vector2(14,14),Vector2(52,52))
		if locked:
			card_icon.modulate = Color("#58606a")
		caption(card,str(c["title"]),Vector2(76,16),26,GOLD if chosen else (Color("#6c7682") if locked else PAPER))
		caption(card,str(c["tag"]),Vector2(76,45),17,MINT if not locked else Color("#58626e"))
		caption(card,str(c["desc"]),Vector2(14,82),20,Color("#66707c") if locked else PAPER)
		var btn_label := GameManager.tx("Seçildi","Chosen") if chosen else (GameManager.tx("Kilitli","Locked") if locked else GameManager.tx("Seç    10 rün + 10 iksir","Pick    10 runes + 10 pot."))
		var btn := action(card,btn_label,Vector2(14,168),Vector2(228,40),pick_boon.bind(i))
		btn.add_theme_font_size_override("font_size",20)
		btn.disabled = chosen or locked or not GameManager.can_buy_boon()
	var foot_text := ""
	if GameManager.boon >= 0:
		foot_text = GameManager.tx("Seçimin mühürlendi. Diğer iki seçenek kalıcı olarak kilitlendi.","Choice sealed. The other two options are permanently locked.")
	elif GameManager.can_buy_boon():
		foot_text = GameManager.tx("Birini seçtiğin anda diğer ikisi kapanır ve kilitlenir.","Picking one immediately closes and locks the other two.")
	else:
		foot_text = GameManager.tx("Kaynak eksik (%d/10 rün, %d/10 kese)    Ocaktan açabilirsin.","Not enough (%d/10 runes, %d/10 pouch)    Open later at forge.") % [GameManager.stones, GameManager.reserve]
	caption(p,foot_text,Vector2(24,362),19,MINT if GameManager.boon >= 0 or GameManager.can_buy_boon() else GOLD)
	var close_text := GameManager.tx("Savaşa dön","Back to battle") if GameManager.boon >= 0 else GameManager.tx("Şimdilik kapat","Close for now")
	var close_btn := action(p,close_text,Vector2(628,354),Vector2(192,42),finish_boon)
	close_btn.grab_focus()

func pick_boon(choice: int) -> void:
	if GameManager.choose_boon(choice):
		if choice == 2 and get_parent().has_method("ensure_companion_dog"):
			get_parent().ensure_companion_dog()
		open_boon_choice()

func finish_boon() -> void:
	close_sheet()
	match GameManager.boon:
		0:
			message(GameManager.tx("Ekstra can kuşanıldı  (%d / %d).","Extra heart equipped  (%d / %d).") % [GameManager.lives, GameManager.max_lives], 4.0)
		1:
			message(GameManager.tx("Rün kalkanı hazır!   F   2.5 sn kalkan (8 sn bekleme)","Rune Shield ready!   F   2.5s shield (8s cooldown)"), 4.5)
		2:
			message(GameManager.tx("Sarnıç tazısı yanında! Düşmanlara saldırır, düşerse 9 sn sonra doğar.","Cistern Hound joined! Attacks foes, revives 9s after falling."), 4.5)

func open_candle_story() -> void:
	var lines := [
		["MIRA", "mira", GameManager.tx("Ayçiğini ezip iksire kattım. Ateşi sabaha karşı düştü. Şu pencereye bak, Coco.", "I crushed the Moondew into the potion. Her fever broke at dawn. Look at that window, Coco.")],
		["COCO", "coco", GameManager.tx("İki mum… O pencereyi nerede görsem tanırım.", "Two candles… I’d know that window anywhere.")],
		["MIRA", "mira", GameManager.tx("Çocuk bu kolyeyi bıraktı. “Eve giden yolu bulsun diye,” dedi.", "The child left this pendant. “So Coco can find the way home,” he said.")]
	]
	open_dialogue(lines, GameManager.tx("KÖZ ÇARŞISI    İKİ MUM", "EMBER MARKET    TWIN CANDLES"))

func open_soldier_cinematic() -> void:
	open_dialogue(SOLDIER_DIALOGUE_EN if GameManager.lang == "en" else SOLDIER_DIALOGUE,
		GameManager.tx("TUTULMA KULESİ    SON UYARI", "ECLIPSE TOWER    FINAL WARNING"))

func open_child_dialogue(on_finished: Callable) -> void:
	open_dialogue(CHILD_DIALOGUE_EN if GameManager.lang == "en" else CHILD_DIALOGUE,
		GameManager.tx("BAKIR KEMERLER    PENCEREDEKİ IŞIK", "COPPER ARCHES    THE WINDOW LIGHT"), on_finished)

func open_dialogue(lines: Array, heading: String, on_finished := Callable()) -> void:
	dialogue = lines
	dialogue_finished = on_finished
	close_sheet()
	GameManager.modal = true
	cinematic_active = true
	cinematic_index = 0
	cinematic_chars = 0.0
	cinematic_t = 0.0
	set_hud_visible(false)
	sheet = Control.new()
	add_child(sheet)
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.05, 0.08, 0.42)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cine_top = plate(sheet, Vector2(0, -58), Vector2(960, 56), Color("#091118"))
	caption(cine_top, heading, Vector2(28, 16), 20, GOLD)
	cine_counter = caption(cine_top, "", Vector2(836, 16), 20, MINT)
	cine_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cine_counter.size.x = 96
	cine_bottom = plate(sheet, Vector2(0, 540), Vector2(960, 174), Color("#101e28f5"))
	var st := cine_bottom.get_theme_stylebox("panel") as StyleBoxFlat
	if st:
		st.border_width_top = 2
		st.border_width_left = 0
		st.border_width_right = 0
		st.border_width_bottom = 0
		st.border_color = LINE
	var portrait_box := plate(cine_bottom, Vector2(30, 22), Vector2(82, 82), Color("#0d1820"))
	var pst := portrait_box.get_theme_stylebox("panel") as StyleBoxFlat
	if pst:
		pst.border_color = GOLD
		pst.set_border_width_all(2)
	cine_portrait = icon(portrait_box, SOLDIER_PORTRAIT, Vector2(3, 3), Vector2(76, 76))
	cine_speaker = caption(cine_bottom, "", Vector2(132, 16), 25, GOLD)
	cine_text = caption(cine_bottom, "", Vector2(132, 48), 22, PAPER)
	cine_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cine_text.size = Vector2(796, 78)
	cine_pips.clear()
	for i in range(dialogue.size()):
		var track := plate(cine_bottom, Vector2(132 + i * 44, 138), Vector2(36, 4), Color("#2a3a44"))
		var fill := ColorRect.new()
		fill.color = Color("#2a3a44")
		fill.size = Vector2(36, 4)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		track.add_child(fill)
		cine_pips.append(fill)
	var skip_lbl := caption(cine_bottom, GameManager.tx("[Esc] Geç", "[Esc] Skip"), Vector2(560, 128), 19, Color("#7d8e98"))
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	skip_lbl.size.x = 120
	cine_hint = caption(cine_bottom, "", Vector2(692, 126), 21, GOLD)
	cine_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cine_hint.size.x = 238
	show_cinematic_line(0)

func show_cinematic_line(idx: int) -> void:
	cinematic_index = idx
	cinematic_chars = 0.0
	var entry: Array = dialogue[idx]
	var speaker: String = entry[0]
	var who: String = entry[1]
	var body: String = entry[2]
	cine_speaker.text = speaker
	cine_speaker.add_theme_color_override("font_color", MINT if who == "coco" else GOLD)
	match who:
		"coco": cine_portrait.texture = COCO_PORTRAIT
		"child": cine_portrait.texture = CHILD_PORTRAIT
		"mira": cine_portrait.texture = GameManager.adventure.face(0)
		_: cine_portrait.texture = SOLDIER_PORTRAIT
	cine_text.text = body
	cine_text.visible_characters = 0
	cine_counter.text = "%02d / %02d" % [idx + 1, dialogue.size()]
	for i in range(cine_pips.size()):
		cine_pips[i].color = GOLD if i == idx else (MINT if i < idx else Color("#2a3a44"))

func advance_cinematic() -> void:
	if not cinematic_active or not is_instance_valid(cine_text):
		return
	var full_len := cine_text.text.length()
	if cine_text.visible_characters < full_len:
		cine_text.visible_characters = full_len
		cinematic_chars = float(full_len)
		return
	if cinematic_index + 1 < dialogue.size():
		show_cinematic_line(cinematic_index + 1)
	else:
		end_dialogue()

func end_dialogue() -> void:
	if dialogue_finished.is_valid():
		dialogue_finished.call()
	dialogue_finished = Callable()
	cinematic_active = false
	set_hud_visible(true)
	if is_instance_valid(sheet):
		sheet.hide()
		sheet.queue_free()
	sheet = null
	# Release modal on the next physics frame so pressing Space to close never makes Coco jump
	await get_tree().physics_frame
	if sheet == null:
		GameManager.modal = false

func show_defeat() -> void:
	sheet = veil()
	if not GameManager.checkpoint.is_empty():
		show_death_choices()
		return
	var p := centered(sheet,Vector2(580,172))
	caption(p,GameManager.tx("Son fener söndü.","The last lantern went out."),Vector2(32,25),40)
	var destination := GameManager.tx("Coco yeniden Fener Rıhtımı’nda uyanıyor…","Coco wakes once more at Lantern Pier…")
	caption(p,destination,Vector2(32,92),24,MINT)
	await get_tree().create_timer(2.0).timeout
	get_tree().change_scene_to_file(GameManager.scene_path(GameManager.retry_after_defeat()))

func show_death_choices() -> void:
	var panel := centered(sheet, Vector2(680, 294))
	var title_text := caption(panel, GameManager.tx("Son fener söndü", "The last lantern went out"), Vector2(0, 19), 36, GOLD)
	title_text.size.x = 680
	title_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var options := [
		[GameManager.tx("Anıtta yeniden doğ", "Revive at the stone"), GameManager.tx("3 CAN", "3 HEARTS"),
			GameManager.tx("7. bölüme ilk vardığındaki asan ve kaynaklarınla yeniden başla.", "Restart with the staff and resources you had upon entering stage 7."), revive_at_stone],
		[GameManager.tx("Bedenini ara", "Seek your body"), GameManager.tx("1 CAN", "1 HEART"),
			GameManager.tx("7. bölümden ruh olarak yola çık. Bedenini bul, tüm kazanımlarınla kaldığın yerden devam et.", "Walk from the stone as a spirit. Reach your body to keep all your gains and resume where you fell."), seek_body]
	]
	for i in 2:
		var card := plate(panel, Vector2(24 + 324*i, 74), Vector2(308, 196), Color("#172d35"))
		var hearts := caption(card, options[i][1], Vector2(18, 13), 23, MINT)
		hearts.size.x = 160
		for j in (3 if i == 0 else 1):
			icon(card, preload("res://Assets/Cistern/heart.png"), Vector2(268 - 23*j, 16), Vector2(20, 18))
		bounded_caption(card, options[i][2], Rect2(18, 47, 272, 88), 21, PAPER)
		var button := action(card, options[i][0], Vector2(16, 137), Vector2(276, 43), options[i][3])
		# Jump also maps to ui_accept. Require a deliberate click on either option.
		button.focus_mode = Control.FOCUS_NONE
		button.button_mask = MOUSE_BUTTON_MASK_LEFT
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func revive_at_stone() -> void:
	if not is_instance_valid(sheet) or not sheet.visible:
		return
	sheet.hide()
	get_tree().change_scene_to_file(GameManager.scene_path(GameManager.retry_after_defeat()))

func seek_body() -> void:
	if not is_instance_valid(sheet) or not sheet.visible:
		return
	close_sheet()
	ttl = 0
	var journey = load("res://Scripts/SpiritJourney.gd").new()
	journey.begin.call_deferred(get_parent())

func show_ending() -> void:
	sheet = veil()
	var sunrise := icon(sheet,preload("res://Assets/Cinematic/shot_01.png"),Vector2.ZERO,Vector2(960,295))
	sunrise.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var p := plate(sheet,Vector2(0,295),Vector2(960,245))
	caption(p,GameManager.tx("BİRİNCİ PERDE","ACT ONE"),Vector2(30,22),20,GOLD)
	caption(p,GameManager.tx("Işıkkemer’de sabah.","Morning over Lightarch."),Vector2(29,52),38)
	caption(p,GameManager.tx("Taçtaki ışık kubbeye döndü. Arıtıcı ilk temiz suyu revire verdi.\nMira pencereyi açtı. Bu sabah ilk kez yeni bir yatak gerekmedi.","Light from the crown returned to the dome. The purifier sent clean water to the ward.\nMira opened the window. For the first time, no new bed was needed."),Vector2(30,108),23)
	action(p,GameManager.tx("Yeniden oyna","Play again"),Vector2(30,182),Vector2(205,45),restart).grab_focus()
	action(p,GameManager.tx("Ana Menü","Main Menu"),Vector2(252,182),Vector2(180,45),go_main_menu)

func restart() -> void:
	GameManager.reset_run()
	get_tree().change_scene_to_file(GameManager.scene_path(1))

func go_main_menu() -> void:
	GameManager.reset_run()
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
