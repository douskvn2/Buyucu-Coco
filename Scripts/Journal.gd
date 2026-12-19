extends "res://Scripts/CisternUI.gd"

var data := GameManager.adventure
var s: Dictionary
var sheet: Control
var bar: Button
var panel: Panel
var tab := 0
var npc := -1
var feedback := ""
var selection := 0
var material := "essence"
var offer_index := 0
var chest_active := false
var chest_ready := false
var interact_held := false
var xp_fill: ColorRect
var xp_text: Label

func _ready() -> void:
	layer = 15
	s = data.state
	bar = action(self,"",Vector2(16,70),Vector2(258,50),open)
	bar.focus_mode = Control.FOCUS_NONE
	caption(bar,GameManager.tx("[I] Çanta","[I] Bag"),Vector2(10,5),20,GOLD)
	xp_text = caption(bar,"",Vector2(94,5),19)
	xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	xp_text.size.x = 153
	var track := ColorRect.new()
	track.color = Color("#0b1720")
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.position = Vector2(11,33)
	track.size = Vector2(236,6)
	bar.add_child(track)
	xp_fill = ColorRect.new()
	xp_fill.color = MINT
	xp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.add_child(xp_fill)
	GameManager.changed.connect(refresh)
	refresh()

func refresh() -> void:
	var fraction := minf(1.0, float(s.xp) / data.needed()) if s.level < data.MAX_LEVEL else 1.0
	xp_fill.size = Vector2(roundf(236*fraction),6)
	xp_text.text = GameManager.tx("Seviye %d","Level %d") % s.level
	if s.points > 0: xp_text.text += GameManager.tx("   %d puan","   %d pts") % s.points
	bar.tooltip_text = "%d / %d XP" % [s.xp,data.needed()] if s.level < data.MAX_LEVEL else GameManager.tx("En yüksek seviye","Max level")

func _process(_delta: float) -> void:
	bar.visible = not GameManager.busy and not GameManager.modal
	if chest_ready:
		var pressed := Input.is_action_pressed("Interact")
		if pressed and not interact_held:
			finish_chest()
		interact_held = pressed

func _input(event: InputEvent) -> void:
	if GameManager.busy or GameManager.in_spirit:
		return
	var key := KEY_NONE
	if event is InputEventKey and event.pressed and not event.echo:
		key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if chest_active:
		if chest_ready and event.is_action_pressed("Interact"):
			get_viewport().set_input_as_handled()
			finish_chest()
		return
	if sheet and (key == KEY_I or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		close()
	elif not GameManager.modal:
		if key == KEY_I:
			get_viewport().set_input_as_handled()
			open()
		elif key == KEY_H:
			get_viewport().set_input_as_handled()
			if not data.heal():
				GameManager.notice.emit(GameManager.tx("Şifa için eksik can ve Mira’nın merhemi gerekir.","You need a missing heart and Mira’s salve."))

func open() -> void:
	if GameManager.modal or GameManager.busy: return
	npc = -1
	switch_tab(0)

func close() -> void:
	if sheet:
		sheet.hide()
		sheet.queue_free()
	sheet = null
	GameManager.modal = false

func switch_tab(which: int) -> void:
	tab = which
	feedback = ""
	rebuild()

func btn(words: String, x: int, y: int, width: int, callback: Callable, px := 20) -> Button:
	var b := action(panel,words,Vector2(x,y),Vector2(width,36),callback)
	b.add_theme_font_size_override("font_size",px)
	return b

func label(words: String, x: int, y: int, width: int, height := 28, color := PAPER, px := 21) -> Label:
	return bounded_caption(panel,words,Rect2(x,y,width,height),px,color)

func section(x: int, y: int, w: int, h: int, color := Color("#152a34")) -> Panel:
	var box := plate(panel,Vector2(x,y),Vector2(w,h),color)
	var style := box.get_theme_stylebox("panel") as StyleBoxFlat
	style.border_color = Color("#395058")
	return box

func line(x: int,y: int,w: int,h: int,color: Color) -> void:
	var rect := ColorRect.new()
	rect.position = Vector2(x,y)
	rect.size = Vector2(w,h)
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(rect)

func highlighted(button: Button, color: Color) -> void:
	var style := button.get_theme_stylebox("normal") as StyleBoxFlat
	style.bg_color = Color("#293e43")
	style.border_color = color
	style.set_border_width_all(2)
	button.add_theme_color_override("font_color",color)

func primary(button: Button) -> void:
	var style := button.get_theme_stylebox("normal") as StyleBoxFlat
	style.bg_color = Color("#24554f")
	style.border_color = MINT
	button.add_theme_color_override("font_color",Color("#e0ffec"))
	button.add_theme_color_override("font_disabled_color",Color("#a6b5b6"))

func rebuild() -> void:
	close()
	GameManager.modal = true
	sheet = veil()
	panel = centered(sheet, Vector2(834,474))
	var frame := panel.get_theme_stylebox("panel") as StyleBoxFlat
	frame.bg_color = Color("#0d1b25")
	frame.set_border_width_all(2)
	frame.shadow_color = Color("#00000080")
	frame.shadow_size = 8
	for x in [4,818]:
		for y in [4,458]:
			line(x,y,12,12,LINE)
			line(x+3,y+3,6,6,GOLD)
	line(21,63,792,1,LINE)
	btn(GameManager.tx("Kapat","Close"),724,16,85,close)
	if npc >= 0:
		render_shop()
	else:
		var tabs := [GameManager.tx("Ekipman","Equipment"),GameManager.tx("Malzemeler","Materials"),
			GameManager.tx("Yetenekler","Talents")+" (%d)" % s.points,GameManager.tx("Görevler","Quests")]
		for i in tabs.size():
			var b := btn(tabs[i],24+i*141,16,134,switch_tab.bind(i))
			if tab == i:
				highlighted(b,GOLD)
				line(24+i*141,61,134,3,GOLD)
		label(GameManager.tx("Seviye %d","Level %d") % s.level,606,21,111,27,MINT,22)
		match tab:
			0: inventory()
			1: materials()
			2: talents()
			3: quests()
	line(23,423,788,1,Color("#40545a"))
	label(feedback,26,431,782,29,MINT,20)

func item_name(id: int) -> String:
	var plus := " +%d" % s.bag[id] if s.bag.get(id,0) > 0 else ""
	return data.title(data.ITEMS[id][0]) + plus

func inventory() -> void:
	var ids: Array = s.bag.keys()
	selection = clampi(selection,0,ids.size()-1)
	var current: int = ids[selection]
	var item: Array = data.ITEMS[current]
	var rarity: Color = data.COLORS[item[2]]
	label(GameManager.tx("Kuşandıkların","Equipped"),25,72,226,28,GOLD,23)
	label(GameManager.tx("Çantandaki eşyalar","In your bag"),281,72,240,28,GOLD,23)
	for slot in 4:
		var y := 105 + slot * 61
		var id: int = s.worn[slot]
		if id >= 0:
			var b := action(panel,"",Vector2(24,y),Vector2(238,55),select_item.bind(ids.find(id)))
			if id == current: highlighted(b,rarity)
			icon(panel,data.artwork(id),Vector2(32,y+5),Vector2(44,44))
			label(item_name(id),83,y+23,173,28,data.COLORS[data.ITEMS[id][2]],21)
		else:
			section(24,y,238,55)
			label(GameManager.tx("Boş","Empty"),83,y+23,165,25,Color("#95a9b2"))
		label(data.title(data.SLOTS[slot]),83,y+4,170,20,GOLD,17)
	section(24,349,238,62)
	if GameManager.element >= 0:
		icon(panel,GameManager.staff_textures[GameManager.element],Vector2(32,352),Vector2(43,55))
		label(GameManager.tx("Asa","Staff"),83,356,155,20,GOLD,17)
		label(GameManager.tx("%s   Seviye %d/3","%s   Rank %d/3") % [GameManager.element_name(GameManager.element),GameManager.rank_value],83,376,170)
	else:
		label(GameManager.tx("Asanı 6. bölümde döv.","Craft a staff in stage 6."),36,361,210,42)
	for i in 9:
		var x := 281 + i%3*76
		var y := 105 + floori(i/3.0)*76
		if i >= ids.size():
			section(x,y,68,68,Color("#101f29"))
			continue
		var id: int = ids[i]
		var b := action(panel,"",Vector2(x,y),Vector2(68,68),select_item.bind(i))
		b.tooltip_text = item_name(id) + "\n" + data.effect(id)
		var color: Color = data.COLORS[data.ITEMS[id][2]]
		if i == selection: highlighted(b,GOLD)
		icon(panel,data.artwork(id),Vector2(x+7,y+5),Vector2(54,54))
		line(x+8,y+61,52,3,color)
	section(281,349,221,62)
	icon(panel,data.material_icon("tonics"),Vector2(287,358),Vector2(42,42))
	var salve := btn(GameManager.tx("[H] Merhem  %d","[H] Salve  %d") % s.tonics,334,362,160,use_salve)
	salve.disabled = s.tonics < 1 or GameManager.lives >= GameManager.max_lives
	section(521,82,289,329)
	line(522,82,287,3,rarity)
	icon(panel,data.artwork(current),Vector2(620,92),Vector2(90,90))
	label(item_name(current),536,187,259,33,rarity,28)
	label(data.title(data.RARITY[item[2]])+"   "+data.title(data.SLOTS[item[1]]),536,222,256,24,GOLD,19)
	label(data.effect(current),536,250,262,36,PAPER,21)
	var worn: int = s.worn[item[1]]
	var details := GameManager.tx("Geliştirme seviyesi %d/2","Upgrade rank %d/2") % s.bag[current]
	if worn >= 0 and worn != current:
		details = GameManager.tx("Şu an ","Wearing ") + item_name(worn) + "\n" + data.effect(worn)
	label(details,536,290,260,57,MINT,19)
	var equip_btn := btn(GameManager.tx("Kuşanıldı","Equipped") if worn == current else GameManager.tx("Kuşan","Equip"),536,360,259,equip.bind(current))
	equip_btn.disabled = worn == current
	primary(equip_btn)
	if feedback.is_empty():
		feedback = GameManager.tx("Çantadan bir eşya seç. Kuşandığın eşyaları çarşıda Ares geliştirebilir.","Select an item. Visit Ares to upgrade your equipped gear.")

func materials() -> void:
	var keys := data.MATERIALS.keys()
	for i in keys.size():
		var key: String = keys[i]
		var y := 77 + i*48
		var b := action(panel,"",Vector2(25,y),Vector2(269,44),choose_material.bind(key))
		if key == material: highlighted(b,MINT)
		icon(panel,data.material_icon(key),Vector2(32,y+3),Vector2(38,38))
		label(data.title(data.MATERIALS[key]),80,y+9,159,26)
		label(str(data.quantity(key)),236,y+8,50,28,GOLD,22)
	section(311,77,499,333)
	icon(panel,data.material_icon(material),Vector2(330,88),Vector2(80,80))
	label(data.title(data.MATERIALS[material]),427,98,357,34,GOLD,30)
	label(GameManager.tx("Çantanda %d tane var.","You have %d.") % data.quantity(material),427,134,344,27,MINT)
	line(333,178,454,1,LINE)
	label(GameManager.tx("Ne işe yarar?","What does it do?"),334,189,455,26,GOLD,22)
	label(data.usage(material),334,218,453,78,PAPER,21)
	label(GameManager.tx("Nerede bulurum?","Where can I find it?"),334,301,455,26,GOLD,22)
	label(data.source(material),334,329,453,72,PAPER,21)
	feedback = GameManager.tx("Kapıya gereken iksirler ayrılır. Çarşıda yalnızca kesendeki iksirleri harcarsın.","Gate potions are kept separate. Only spare potions can be spent at the market.")

func choose_material(key: String) -> void:
	material = key
	rebuild()

func select_item(i: int) -> void:
	selection = i
	feedback = ""
	rebuild()

func equip(id: int) -> void:
	data.equip(id)
	feedback = GameManager.tx("%s kuşanıldı.","Equipped %s.") % item_name(id)
	AudioManager.local(&"rune")
	rebuild()

func use_salve() -> void:
	if data.heal():
		feedback = GameManager.tx("Bir kalp yenilendi.","One heart restored.")
	rebuild()

func talents() -> void:
	for i in 3:
		var x := 22+i*267
		var rank: int = s.talents[i]
		plate(panel,Vector2(x,76),Vector2(255,335),Color("#142932"))
		label(data.title(data.TREES[i])+"   %d/3" % rank,x+16,92,225,32,GOLD,25)
		for j in 3:
			var shade := MINT if rank > j else (PAPER if rank == j else Color("#899ca5"))
			var y := 142+j*65
			plate(panel,Vector2(x+20,y+6),Vector2(12,12),shade)
			if j < 2: plate(panel,Vector2(x+25,y+19),Vector2(2,50),LINE)
			label(data.title(data.TALENTS[i][j]),x+45,y,200,53,shade,20)
		var b := btn(GameManager.tx("1 puan harca","Spend 1 point") if rank < 3 else GameManager.tx("Usta","Mastered"),x+16,353,223,learn.bind(i))
		b.disabled = s.points < 1 or rank >= 3
	feedback = GameManager.tx("Her seviyede 1 puan kazanırsın. Daldaki beceriler sırayla açılır.","Earn one point per level. Skills unlock in order within a branch.")

func learn(i: int) -> void:
	data.learn(i)
	AudioManager.local(&"forge")
	rebuild()

func quests() -> void:
	label(GameManager.tx("İki Mum","Twin Candles"),26,77,346,34,GOLD,27)
	var text := GameManager.tx("Bakır Kemerler’de fenerin yanındaki çocukla konuş.","Talk to the child at Copper Arches.")
	if s.cured: text = GameManager.tx("İlaç eve ulaştı. İki Mum kolyesi sende.","The medicine reached home. You received the Twin Candles pendant.")
	elif s.child and s.herb: text = GameManager.tx("Ayçiğini ve 1 kese iksirini çarşıda Mira’ya götür.","Bring Moondew and 1 pouch potion to Mira in the market.")
	elif s.child: text = GameManager.tx("4. bölümde Zehirli Kökler sandığından Ayçiği al. 6. bölümde Mira’yı bul.","Take Moondew from Poisoned Roots in stage 4. Meet Mira in stage 6.")
	if not s.cured and ((not s.child and GameManager.level > 2) or (GameManager.level > 4 and not s.herb)):
		text = GameManager.tx("Bu yolculukta kaçırıldı. 2. bölümde çocukla konuş, 4’te Ayçiği al.","Missed this run. Talk to the child in stage 2 and find Moondew in stage 4.")
	label(text,26,117,362,104)
	label(GameManager.tx("Lonca nöbeti","Guild watch"),26,235,345,34,GOLD,27)
	var contract := GameManager.tx("Köz Çarşısı’nda Ekin’den görev al.","Meet Ekin in the Ember Market.")
	if s.guild: contract = GameManager.tx("Düşmanları yen  %d/5. Ödül için Ekin’e dön.","Defeat enemies  %d/5. Return to Ekin.") % mini(5,s.kills)
	if s.paid: contract = GameManager.tx("Tamamlandı. Lonca Arması sende.","Completed. You have the Guild Crest.")
	label(contract,26,277,360,104)
	for i in 4:
		var y := 75+85*i
		var done: bool = i in s.cleared
		icon(panel,data.portrait(i+4),Vector2(409,y),Vector2(58,62))
		label("%02d   %s" % [data.DUNGEONS[i],data.title(data.NAMES[i])],481,y,323,30,MINT if done else GOLD,24)
		label(GameManager.tx("Sandık açıldı","Chest opened") if done else data.title(data.ITEMS[i+4][0]),481,y+33,315,34)
	feedback = GameManager.tx("6. bölümden itibaren Rün Ocağı’ndan Köz Çarşısı’na gidebilirsin.","From stage 6, use the forge to reach the Ember Market.")

func shop(id: int) -> void:
	npc = id
	choose_offer(0)

func choose_offer(i: int) -> void:
	offer_index = i
	feedback = ""
	rebuild()

func shop_offers() -> Array:
	var offers := []
	match npc:
		0:
			offers.append(["tonic",-1,GameManager.tx("Şifa merhemi","Healing salve"),data.material_icon("tonics")])
			if s.child and not s.cured:
				offers.append(["cure",2,GameManager.tx("İki Mum görevi","Twin Candles quest"),data.artwork(2)])
		1:
			for id in s.worn:
				if id >= 0: offers.append(["refine",id,item_name(id),data.artwork(id)])
			var staff: Texture2D = GameManager.staff_textures[GameManager.element] if GameManager.element >= 0 else data.material_icon("crystals")
			offers.append(["edge",-1,GameManager.tx("Asa işlemesi","Staff etching"),staff])
		2:
			offers.append(["ring",3,GameManager.tx("Kum Saati yüzüğü","Hourglass ring"),data.artwork(3)])
			offers.append(["extract",-1,GameManager.tx("1 simya özü","1 alchemy extract"),data.material_icon("essence")])
			offers.append(["distill",-1,GameManager.tx("1 rün taşı","1 rune stone"),data.material_icon("stones")])
			offers.append(["convert",-1,GameManager.tx("3 rün taşı","3 rune stones"),data.material_icon("stones")])
		3:
			offers.append(["claim" if s.guild else "guild",8,GameManager.tx("Lonca nöbeti","Guild watch"),data.artwork(8)])
	return offers

func render_shop() -> void:
	icon(panel,data.face(npc),Vector2(24,8),Vector2(50,50))
	label(data.title(data.NPCS[npc]),85,16,375,38,GOLD,30)
	for i in 2:
		var mat := "stones" if i == 0 else "reserve"
		icon(panel,data.material_icon(mat),Vector2(450+126*i,19),Vector2(28,28))
		label("%d %s" % [data.quantity(mat),GameManager.tx("rün","runes") if i == 0 else GameManager.tx("iksir","potions")],484+126*i,20,99,30)
	var offers := shop_offers()
	offer_index = clampi(offer_index,0,offers.size()-1)
	var headings := [GameManager.tx("Mira’nın tarifleri","Mira’s recipes"),GameManager.tx("Geliştirmek için seç","Select an upgrade"),GameManager.tx("Almak istediğini seç","Choose what to receive"),GameManager.tx("Lonca görevi","Guild contract")]
	label(headings[npc],26,77,264,30,MINT,22)
	for i in offers.size():
		var y := 115 + i*58
		var b := action(panel,"",Vector2(24,y),Vector2(262,52),choose_offer.bind(i))
		if i == offer_index: highlighted(b,GOLD)
		icon(panel,offers[i][3],Vector2(31,y+4),Vector2(44,44))
		label(offers[i][2],84,y+11,192,28,PAPER,21)
	if npc in [0,3]:
		icon(panel,data.face(npc),Vector2(87,242),Vector2(128,157))
	var entry: Array = offers[offer_index]
	var key: String = entry[0]
	var id: int = entry[1]
	section(302,77,508,333)
	icon(panel,entry[3],Vector2(323,89),Vector2(66,66))
	label(entry[2],402,97,383,33,GOLD,28)
	var summary := ""
	var detail := ""
	var verb := GameManager.tx("Takas et","Trade")
	match key:
		"refine","edge":
			var etch := key == "edge"
			var level: int = s.edge if etch else s.bag[id]
			var cap := 3 if etch else 2
			summary = GameManager.tx("Tüm asalar","All staves") if etch else data.title(data.SLOTS[data.ITEMS[id][1]])
			summary += GameManager.tx("    Geliştirme %d/%d","    Upgrade %d/%d") % [level,cap]
			var before := GameManager.tx("Büyü hasarı +%d%%","Spell damage +%d%%") % (level*4) if etch else data.effect(id)
			var after := GameManager.tx("Büyü hasarı +%d%%","Spell damage +%d%%") % ((level+1)*4) if etch else data.effect(id,1)
			label(GameManager.tx("Şimdi","Current"),324,168,146,26)
			label(before,467,168,325,28)
			label(GameManager.tx("Geliştirince","Upgraded"),324,197,146,26,MINT)
			label(after if level < cap else GameManager.tx("En yüksek seviye","Fully upgraded"),467,197,325,28,MINT)
			verb = GameManager.tx("Asalara işle","Etch staves") if etch else GameManager.tx("Eşyayı geliştir","Upgrade item")
		"tonic":
			summary = GameManager.tx("Bu koşuda kalan üretim hakkın %d/%d","Brews left this run %d/%d") % [data.salves_left(),data.SALVES_PER_RUN]
			detail = GameManager.tx("Bir tariften 1 kavanoz çıkar. [H] ile 1 kalp doldur. Çantandaki merhem %d/1.","One recipe makes 1 jar. Press [H] to restore 1 heart. Jars carried %d/1.") % s.tonics
			verb = GameManager.tx("Merhem hazırla","Brew salve")
		"cure":
			summary = GameManager.tx("Ödülün İki Mum kolyesi ve 60 XP.","Reward includes Twin Candles and 60 XP.")
			detail = GameManager.tx("Çocuğun annesi için ilaç hazırla. Kolye, darbe sonrası korumanı 0,25 saniye uzatır.","Brew medicine for the child’s mother. The pendant extends hit protection by 0.25s.")
			verb = GameManager.tx("İlacı hazırla","Make medicine")
		"ring":
			summary = data.effect(id)
			detail = GameManager.tx("Nadir yüzük. Etkiyi kazanmak için çantanda yüzüğü kuşan.","Rare ring. Equip it in your bag to apply its bonus.")
			verb = GameManager.tx("Yüzüğü al","Buy ring")
		"distill","extract","convert":
			var mat := "essence" if key == "extract" else "stones"
			summary = GameManager.tx("Çantanda %d tane var.","You have %d.") % data.quantity(mat)
			detail = data.usage(mat)
		"claim","guild":
			summary = GameManager.tx("Lonca Arması, 3 rün, 2 iksir ve 75 XP","Guild Crest, 3 runes, 2 potions and 75 XP")
			detail = GameManager.tx("Görevi aldıktan sonra beş düşman yen. Lonca Arması hareket hızını %%%d artırır.","Defeat five enemies after accepting. The Guild Crest increases movement speed by %d%%.") % data.value_at_rank(id,0)
			verb = GameManager.tx("Ödülü al","Claim reward") if s.guild else GameManager.tx("Görevi kabul et","Accept contract")
	label(summary,402,132,384,26,MINT,20)
	if not detail.is_empty(): label(detail,324,165,462,63,PAPER,20)
	line(323,231,465,1,LINE)
	var costs := data.costs(key)
	if costs.is_empty():
		label(GameManager.tx("Yenilen düşman    %d / 5","Enemies defeated    %d / 5") % mini(5,s.kills),324,268,453,35,GOLD,25)
	else:
		label(GameManager.tx("Harcanacak","Cost"),325,237,180,23,GOLD,19)
		label(GameManager.tx("Çantanda","Owned"),580,237,110,23,GOLD,19)
		label(GameManager.tx("Kalan","After"),706,237,88,23,GOLD,19)
		var y := 263
		for mat in costs:
			var count := data.quantity(mat)
			var left: int = count - costs[mat]
			var tone := MINT if left >= 0 else Color("#ffa18d")
			icon(panel,data.material_icon(mat),Vector2(323,y),Vector2(29,29))
			label("%d %s" % [costs[mat],data.title(data.MATERIALS[mat])],362,y+2,210,25)
			label(str(count),589,y+2,105,25,tone)
			label(str(left) if left>=0 else GameManager.tx("Eksik","Short"),709,y+2,80,25,tone)
			y += 33
	var reason := data.blocked(key,id)
	var purchase := btn(verb,324,357,463,trade.bind(key,id),22)
	purchase.disabled = not reason.is_empty()
	primary(purchase)
	if purchase.disabled:
		label(reason,324,329,459,24,Color("#ffae91"),18)
	if not feedback.is_empty(): return
	if key == "tonic" and (s.tonics > 0 or data.salves_left() == 0):
		feedback = data.usage("tonics")
		return
	for mat in costs:
		if data.quantity(mat) < costs[mat]:
			feedback = data.source(mat)
			return
	feedback = [
		GameManager.tx("Mira yalnızca kapıdan artan kese iksirlerini kullanır.","Mira uses only spare potions."),
		GameManager.tx("Ares kuşandığın eşyaları geliştirir. Eşya değiştirmek için çantanı aç.","Ares upgrades equipped gear. Change equipment in your bag."),
		GameManager.tx("Soldan bir takas seç. Harcayacağın ve alacağın miktarları kontrol et.","Select a trade and review the cost and result."),
		GameManager.tx("İlerlemek için görevi kabul et. İlerlemeyi Görevler sekmesinden takip et.","Accept the contract and track your progress under Quests.")
	][npc]

func trade(key: String, id := -1) -> void:
	if not data.trade(key,id):
		feedback = data.blocked(key,id)
		rebuild()
		return
	AudioManager.local(&"forge")
	match key:
		"cure":
			get_parent().areas.room.queue_redraw()
			close()
			var hud = get_parent().get_node("HUD")
			hud.message(GameManager.tx("İki Mum kolyesi ve 60 XP kazandın.","Received Twin Candles and 60 XP."), 5.0)
			hud.open_candle_story()
			return
		"refine": feedback = "%s    %s" % [item_name(id),data.effect(id)]
		"edge": feedback = GameManager.tx("Asa işlemesi tamamlandı. Toplam işleme bonusu +%d%%.","Etching complete. Total etching bonus +%d%%.") % (4*s.edge)
		"tonic": feedback = GameManager.tx("1 merhem aldın. [H] ile bir kalp doldur.","Received 1 salve. Press [H] to restore one heart.")
		"ring": feedback = GameManager.tx("Kum Saati yüzüğünü kuşandın.","Hourglass ring equipped.") if 3 in s.worn else GameManager.tx("Kum Saati yüzüğü çantanda. [I] ile kuşan.","Hourglass ring added. Press [I] to equip.")
		"extract": feedback = GameManager.tx("1 simya özü aldın. Merhem için %d öz ve %d kese iksiri gerekir.","Received 1 extract. A salve takes %d extracts and %d spare potions.") % data.salve_recipe()
		"distill","convert": feedback = GameManager.tx("Çantana %d rün taşı eklendi.","Received %d rune stones.") % (3 if key == "convert" else 1)
		"guild": feedback = GameManager.tx("Nöbet başladı. Beş düşman yen ve Ekin’e dön.","Defeat five enemies and return to Ekin.")
		"claim": feedback = GameManager.tx("Lonca Arması, 3 rün taşı, 2 kese iksiri ve 75 XP aldın.","Received the Guild Crest, 3 stones, 2 potions and 75 XP.")
	rebuild()

func open_chest(chest: Node2D, index: int) -> void:
	if chest_active or GameManager.modal or index in s.cleared: return
	chest_active = true
	GameManager.modal = true
	var hud = get_parent().get_node("HUD")
	hud.set_hud_visible(false)
	var previous_level: int = s.level
	data.reward(index)
	hud.ttl = 0
	var item := index+4
	await chest.open_chest(item)
	await get_tree().create_timer(0.38,false).timeout
	sheet = veil()
	sheet.color = Color(0.025,0.045,0.065,0.24)
	panel = plate(sheet,Vector2(45,58),Vector2(596,424),Color("#0d1b25"))
	var color: Color = data.COLORS[data.ITEMS[item][2]]
	line(1,1,594,4,color)
	label(data.title(data.NAMES[index]),26,19,382,27,GOLD,23)
	var xp := "+%d XP" % (55+10*index)
	if previous_level >= data.MAX_LEVEL: xp = GameManager.tx("En yüksek seviye","Max level")
	elif previous_level < s.level: xp += GameManager.tx("   Seviye %d","   Level %d") % s.level
	label(xp,367,19,203,27,MINT,20).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	section(25,55,546,130,Color("#192e38"))
	icon(panel,data.artwork(item),Vector2(38,68),Vector2(104,104))
	label(item_name(item),157,63,399,34,color,30)
	label(data.title(data.RARITY[data.ITEMS[item][2]]) + "  " + data.title(data.SLOTS[data.ITEMS[item][1]]),157,99,392,25,GOLD,20)
	label(data.effect(item),157,125,390,26,PAPER,22)
	var status := GameManager.tx("Kuşanıldı","Equipped") if item in s.worn else GameManager.tx("Çantana eklendi. [I] ile kuşan.","Added to your bag. Press [I] to equip.")
	label(status,157,151,395,24,MINT,19)
	var loot: Dictionary = data.LOOT[index]
	for i in loot.size():
		var mat: String = loot.keys()[i]
		var x := 26 + i%2*279
		var y := 193 + floori(i/2.0)*54
		icon(panel,data.material_icon(mat),Vector2(x,y),Vector2(47,47))
		label("+%d   %s" % [loot[mat],data.title(data.MATERIALS[mat])],x+57,y+10,205,30)
	var info := [
		GameManager.tx("Ayçiği ve simya özünü Köz Çarşısı’nda Mira’ya götür.","Take Moondew and extract to Mira at the Ember Market."),
		GameManager.tx("Niko her kadim rün için 3 rün taşı verir.","Niko pays 3 rune stones for each ancient rune."),
		GameManager.tx("Ares kristallerle tüm asalarının hasarını artırır.","Ares uses crystals to increase damage for all staves."),
		GameManager.tx("Mira özden merhem yapar. Ares kristalle asalarını güçlendirir.","Mira brews salves from extract. Ares uses crystals on staves.")
	]
	label(info[index],26,311,544,44,MINT,20)
	var exit := btn(GameManager.tx("[E] Bölüme dön","[E] Return to stage"),26,365,544,finish_chest,22)
	primary(exit)
	exit.grab_focus()
	interact_held = Input.is_action_pressed("Interact")
	chest_ready = true

func finish_chest() -> void:
	if not chest_ready: return
	chest_ready = false
	sheet.hide()
	# Keep this press from reaching the dungeon gate in Stage._process.
	await get_tree().create_timer(0.0, false).timeout
	get_parent().areas.leave()
	get_parent().get_node("HUD").set_hud_visible(true)
	chest_active = false
	close()
