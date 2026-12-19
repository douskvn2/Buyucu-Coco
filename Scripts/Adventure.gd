extends RefCounted

const DUNGEONS := [4, 7, 10, 12]
const NAMES := [["Zehirli Kökler","Poisoned Roots"], ["Unutulmuş Mahzen","Forgotten Crypt"],
	["Kristal Madenleri","Crystal Mines"], ["Yasak Laboratuvar","Forbidden Laboratory"]]
const GUARDIANS := [["Kör Kök","Blind Root"], ["Tunç Bekçi","Bronze Sentinel"],
	["Prizma Devi","Prism Giant"], ["Veba Ustası","Plague Master"]]
const NPCS := [["Şifacı Mira","Healer Mira"], ["Demirci Ares","Smith Ares"],
	["Gezgin Niko","Trader Niko"], ["Lonca Kaptanı Ekin","Captain Ekin"]]
const SLOTS := [["Şapka","Hat"], ["Pelerin","Cloak"], ["Kolye","Pendant"], ["Yüzük","Ring"]]
const RARITY := [["Sıradan","Common"], ["Nadir","Rare"], ["Destansı","Epic"], ["Efsanevi","Legendary"]]
const COLORS := [Color("#c3c6bc"),Color("#8dcdf5"),Color("#dbabff"),Color("#ffc172")]
# Name, slot, rarity, modifier, base value, value per refinement.
const ITEMS := [
	[["Çırak Şapkası","Apprentice Hat"],0,0,"power",2,2],
	[["Gezgin Pelerini","Traveller Cloak"],1,0,"speed",2,2],
	[["İki Mum","Twin Candles"],2,1,"grace",25,10],
	[["Kum Saati","Hourglass"],3,1,"haste",10,2],
	[["Kök Örgüsü","Rootweave"],1,1,"grace",20,10],
	[["Tunç Mühür","Bronze Seal"],3,1,"power",8,2],
	[["Prizma Tacı","Prism Crown"],0,2,"power",10,2],
	[["Gece Dokuması","Nightweave"],1,3,"haste",14,2],
	[["Lonca Arması","Guild Crest"],2,2,"speed",6,2]
]
const STATS := {"power":["Büyü hasarı","Spell damage"],"speed":["Hareket hızı","Movement speed"],
	"haste":["Q bekleme süresi","Q cooldown"],"grace":["Hasar sonrası koruma","Hit protection"]}
const TREES := [["Element","Elements"],["Hayatta kalma","Survival"],["Ruh","Spirit"]]
const TALENTS := [
	[["+%6 büyü hasarı","+6% spell damage"],["Q beklemesi −%6","−6% Q cooldown"],["+%10 büyü hasarı","+10% spell damage"]],
	[["Darbe koruması +0,25 sn","+0.25s hit protection"],["Merhem için 1 iksir daha az","Salves cost 1 less potion"],["+1 azami can","+1 maximum heart"]],
	[["+%5 hareket hızı","+5% movement speed"],["Ruh hızı +%20","+20% spirit speed"],["Diriliş koruması +2 sn","+2s revival protection"]]
]
const MATERIALS := {
	"stones": ["Rün taşı","Rune stone"],
	"reserve": ["Kese iksiri","Spare potion"],
	"essence": ["Simya özü","Alchemy extract"],
	"crystals": ["Asa kristali","Staff crystal"],
	"sigils": ["Kadim rün","Ancient rune"],
	"herb": ["Ayçiği","Moondew"],
	"tonics": ["Merhem","Salve"]
}
const SOURCES := {
	"stones": ["Yerdeki yeşil taşları topla. Niko ayrıca 3 kese iksirine 1 taş verir.", "Collect green stones or trade 3 spare potions for 1 stone at Niko’s."],
	"reserve": ["Kapı için gereken iksirleri topladıktan sonra bulduğun her mor iksir kesene girer.", "Once you meet the gate quota, every extra purple potion goes into your pouch."],
	"essence": ["Zehirli Kökler ve Yasak Laboratuvar sandıklarında bulunur. Niko 1 rün taşına 1 öz verir.", "Found in Poisoned Roots and Forbidden Laboratory. Niko trades 1 rune stone for 1 extract."],
	"crystals": ["Kristal Madenleri ve Yasak Laboratuvar sandıklarından çıkar.", "Found in Crystal Mines and Forbidden Laboratory chests."],
	"sigils": ["7. bölümdeki Unutulmuş Mahzen sandığında 2 tane var.", "The Forgotten Crypt chest in stage 7 holds two."],
	"herb": ["4. bölümde Zehirli Kökler zindanının üç mührünü kır ve sandığı aç.", "Break all three seals and open the Poisoned Roots chest in stage 4."],
	"tonics": ["Köz Çarşısı’nda Mira’ya %d simya özü ve %d kese iksiri götür.", "Take %d extracts and %d spare potions to Mira in the Ember Market."]
}
const USES := {
	"stones": ["Rün Ocağı’nda asa yapar ve güçlendirirsin. Ares de ekipman geliştirirken rün taşı kullanır.", "Craft and upgrade staves at the forge. Ares uses stones to improve equipment."],
	"reserve": ["Mira merhem yapar. Ares ekipmanını geliştirir. Rün Ocağı’nda Q yeteneğini açabilirsin.", "Brew salves with Mira, upgrade gear with Ares or unlock your Q skill at the forge."],
	"essence": ["Bitkilerden çıkarılan şifa malzemesi. Mira %d öz ve %d kese iksirinden 1 merhem yapar.", "A healing ingredient from plants. Mira brews 1 salve from %d extracts and %d spare potions."],
	"crystals": ["Ares 1 kristal ve 2 rün taşıyla tüm asalarının büyü hasarını %4 artırır. Üç kez uygulanabilir.", "Ares uses 1 crystal and 2 rune stones to add 4% spell damage to all staves, up to three times."],
	"sigils": ["Gezgin Niko’ya ver. Her kadim rün karşılığında 3 rün taşı alırsın.", "Trade each ancient rune to Niko for 3 rune stones."],
	"herb": ["İki Mum görevinde çocuğun annesi için kullanılır. Mira’ya 1 Ayçiği ve 1 kese iksiri götür.", "For the Twin Candles quest, bring 1 Moondew and 1 spare potion to Mira to heal the child’s mother."],
	"tonics": ["[H] ile 1 kalp doldur. Bir kavanoz taşıyabilirsin. Bu koşuda kalan üretim hakkın %d/%d.", "Press [H] to heal 1 heart. Carry one jar at a time. Brews left this run %d/%d."]
}
const LOOT := [
	{"stones":2,"reserve":3,"herb":1,"essence":3},
	{"stones":5,"reserve":2,"sigils":2},
	{"stones":3,"reserve":3,"crystals":3},
	{"stones":4,"reserve":4,"essence":3,"crystals":2}
]
const MAX_LEVEL := 10
const SALVES_PER_RUN := 2
var state := {
	"xp":0, "level":1, "points":0, "talents":[0,0,0], "bag":{0:0,1:0}, "worn":[0,1,-1,-1],
	"cleared":[], "herb":false, "child":false, "cured":false, "guild":false, "kills":0,
	"paid":false, "crystals":0, "essence":0, "tonics":0, "salves_brewed":0, "edge":0, "sigils":0
}

func title(pair: Array) -> String:
	return pair[1] if GameManager.lang == "en" else pair[0]

func face(id: int) -> Texture2D:
	var names := ["mira", "ares", "niko", "ekin"]
	return load("res://Assets/Cistern/%s_portrait.png" % names[id])

func portrait(id: int) -> AtlasTexture:
	var image := AtlasTexture.new()
	image.atlas = load("res://Assets/Cistern/denizens.png")
	image.region = Rect2((id%4)*64, floori(id/4.0)*64, 64, 64)
	return image

func needed() -> int:
	return 45 + state.level * 15

func earn(amount: int) -> void:
	if GameManager.training_mode or GameManager.in_spirit or state.level >= MAX_LEVEL:
		return
	state.xp += amount
	var old: int = state.level
	while state.level < MAX_LEVEL and state.xp >= needed():
		state.xp -= needed()
		state.level += 1
		state.points += 1
	if old != state.level:
		AudioManager.local(&"forge")
		GameManager.notice.emit(GameManager.tx("Seviye %d oldun! [I] ile yetenek puanını kullan.","Level %d reached! Press [I] to spend talent points.") % state.level)
	GameManager.changed.emit()

func learn(branch: int) -> void:
	if state.points <= 0 or state.talents[branch] >= 3:
		return
	state.points -= 1
	state.talents[branch] += 1
	if branch == 1 and state.talents[1] == 3:
		GameManager.max_lives += 1
		GameManager.lives += 1
	GameManager.changed.emit()

func artwork(id: int) -> AtlasTexture:
	var tex := AtlasTexture.new()
	tex.atlas = load("res://Assets/Cistern/inventory.png")
	tex.region = Rect2((id % 4)*64, floori(id / 4.0)*64, 64, 64)
	return tex

func material_icon(key: String) -> AtlasTexture:
	if key == "reserve":
		# The pouch holds the same potion as the gate. Trim transparent padding for UI slots.
		var bottle := AtlasTexture.new()
		bottle.atlas = load("res://Assets/platformPack_item008.png")
		bottle.region = Rect2(6, 2, 18, 28)
		return bottle
	return artwork(ITEMS.size() + MATERIALS.keys().find(key))

func quantity(key: String) -> int:
	match key:
		"stones": return GameManager.stones
		"reserve": return GameManager.reserve
	return int(state[key])

func adjust(key: String, delta: int) -> void:
	match key:
		"stones": GameManager.stones += delta
		"reserve": GameManager.reserve += delta
		"herb": state.herb = delta > 0
		_: state[key] += delta

func salves_left() -> int:
	return maxi(0, SALVES_PER_RUN - state.salves_brewed)

func salve_recipe() -> Array:
	var price := costs("tonic")
	return [price.essence, price.reserve]

func source(key: String) -> String:
	var words := title(SOURCES[key])
	return words % salve_recipe() if key == "tonics" else words

func usage(key: String) -> String:
	var words := title(USES[key])
	if key == "essence":
		return words % salve_recipe()
	if key == "tonics":
		return words % [salves_left(), SALVES_PER_RUN]
	return words

func value_at_rank(id: int, rank: int) -> int:
	return ITEMS[id][4] + ITEMS[id][5] * rank

func item_value(id: int, extra := 0) -> int:
	return value_at_rank(id, state.bag.get(id,0) + extra)

func effect(id: int, extra := 0) -> String:
	return effect_at_rank(id, state.bag.get(id,0) + extra)

func effect_at_rank(id: int, rank: int) -> String:
	var stat: String = ITEMS[id][3]
	var value := value_at_rank(id, rank)
	var units := "%+d%%" % (-value if stat == "haste" else value)
	if stat == "grace":
		units = "+%.2f s" % (value / 100.0)
		if GameManager.lang == "tr": units = units.replace(".",",") + "n"
	return title(STATS[stat]) + "  " + units

func gear_source(id: int) -> String:
	match id:
		0, 1: return GameManager.tx("Maceraya bu eşyayla başlarsın.", "Part of your starting gear.")
		2: return GameManager.tx("Mira’nın İki Mum görevini tamamla.", "Complete Mira’s Twin Candles quest.")
		3:
			var price := costs("ring")
			return GameManager.tx("Niko’ya %d rün taşı ve %d kese iksiri ver.", "Trade %d rune stones and %d spare potions with Niko.") % [price.stones, price.reserve]
		8: return GameManager.tx("Ekin’in nöbet görevinde beş düşman yen ve ödülünü al.", "Defeat five enemies for Ekin and claim your reward.")
	var vault := id - 4
	return GameManager.tx("%d. bölümde %s zindanının sandığını aç.", "Open the chest in stage %d, %s.") % [DUNGEONS[vault], title(NAMES[vault])]

func bonus(stat: String) -> float:
	if GameManager.training_mode:
		return 0.0
	var value := 0
	for id in state.worn:
		if id >= 0 and ITEMS[id][3] == stat:
			value += item_value(id)
	match stat:
		"power": value += [0,6,6,16][state.talents[0]] + 4 * state.edge
		"speed": value += 5 if state.talents[2] > 0 else 0
		"haste": value += 6 if state.talents[0] >= 2 else 0
		"grace": value += 25 if state.talents[1] > 0 else 0
	return value / 100.0

func equip(id: int) -> void:
	if state.bag.has(id):
		state.worn[ITEMS[id][1]] = id
		GameManager.changed.emit()

func give(id: int) -> void:
	if not state.bag.has(id):
		state.bag[id] = 0
		if state.worn[ITEMS[id][1]] < 0:
			equip(id)

func reward(index: int) -> void:
	if index in state.cleared: return
	state.cleared.append(index)
	give(index + 4)
	for key in LOOT[index]:
		adjust(key, LOOT[index][key])
	earn(55 + 10 * index)
	GameManager.changed.emit()

func heal() -> bool:
	if state.tonics <= 0 or GameManager.lives >= GameManager.max_lives or GameManager.lives < 1:
		return false
	state.tonics -= 1
	GameManager.lives += 1
	AudioManager.local(&"respawn")
	GameManager.changed.emit()
	return true

func costs(key: String) -> Dictionary:
	match key:
		"tonic": return {"essence":3, "reserve":4 if state.talents[1] >= 2 else 5}
		"extract": return {"stones":1}
		"ring": return {"stones":3, "reserve":2}
		"refine": return {"stones":2, "reserve":1}
		"edge": return {"crystals":1, "stones":2}
		"cure": return {"herb":1, "reserve":1}
		"distill": return {"reserve":3}
		"convert": return {"sigils":1}
	return {}

func blocked(key: String, item := -1) -> String:
	match key:
		"ring":
			if state.bag.has(3): return GameManager.tx("Yüzük çantanda.","Ring already owned.")
		"refine":
			if not item in state.worn or item < 0: return GameManager.tx("Önce eşyayı kuşan.","Equip the item first.")
			if state.bag[item] >= 2: return GameManager.tx("Bu eşya en yüksek seviyede.","Item fully upgraded.")
		"edge":
			if GameManager.element < 0: return GameManager.tx("Önce Rün Ocağı’nda asa döv.","Craft a staff at the forge first.")
			if state.edge >= 3: return GameManager.tx("Üç işleme de tamamlandı.","All three etchings complete.")
		"cure":
			if state.cured: return GameManager.tx("Anne iyileşti.","Mother recovered.")
			if not state.child: return GameManager.tx("Önce 2. bölümde çocukla konuş.","Speak to the child in stage 2.")
		"guild":
			if state.guild: return GameManager.tx("Nöbeti kabul ettin.","Contract accepted.")
		"claim":
			if state.paid: return GameManager.tx("Ödülünü aldın.","Reward collected.")
			if not state.guild or state.kills < 5: return GameManager.tx("Önce görevi tamamla.","Complete the contract first.")
		"tonic":
			if salves_left() == 0:
				return GameManager.tx("Bu koşudaki merhem hakkın bitti.","No more salves can be brewed this run.")
			if state.tonics > 0:
				return GameManager.tx("Çantanda merhem var. Önce onu kullan.","Use the salve in your bag first.")
		"extract", "distill", "convert": pass
		_: return GameManager.tx("Geçersiz işlem.","Unavailable.")
	var price := costs(key)
	for mat in price:
		if quantity(mat) < price[mat]:
			return GameManager.tx("%d adet %s eksik.","Missing %d %s.") % [price[mat]-quantity(mat),title(MATERIALS[mat]).to_lower()]
	if price.has("stones") and GameManager.element < 0 and GameManager.stones - price.stones < GameManager.FORGE_COST:
		return GameManager.tx("İlk asan için 5 rün taşı ayrıldı.","5 stones reserved for your first staff.")
	return ""

func trade(key: String, item := -1) -> bool:
	if not blocked(key,item).is_empty(): return false
	var price := costs(key)
	for mat in price:
		adjust(mat,-price[mat])
	match key:
		"tonic":
			state.tonics += 1
			state.salves_brewed += 1
		"extract": state.essence += 1
		"ring": give(3)
		"refine": state.bag[item] += 1
		"edge": state.edge += 1
		"cure":
			state.cured = true
			give(2)
			earn(60)
		"guild": state.guild = true
		"claim":
			state.paid = true
			give(8)
			GameManager.stones += 3
			GameManager.reserve += 2
			earn(75)
		"distill": GameManager.stones += 1
		"convert": GameManager.stones += 3
	GameManager.changed.emit()
	return true
