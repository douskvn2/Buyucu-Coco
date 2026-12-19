extends "res://Scripts/CisternUI.gd"

const BG_TEX := preload("res://Assets/UI/menu_bg.png")
const BTN_NORMAL := preload("res://Assets/UI/btn_normal.png")
const BTN_HOVER := preload("res://Assets/UI/btn_hover.png")
const BTN_PRESSED := preload("res://Assets/UI/btn_pressed.png")
const ICON_SETTINGS := preload("res://Assets/UI/icon_settings.png")
const ICON_CLOSE := preload("res://Assets/UI/icon_close.png")
const ICON_SPEAKER := preload("res://Assets/UI/icon_speaker.png")
const DIVIDER_TEX := preload("res://Assets/UI/ui_divider.png")
const SKILL_ICONS := [
	preload("res://Assets/Cistern/skill0.png"),
	preload("res://Assets/Cistern/skill1.png"),
	preload("res://Assets/Cistern/skill2.png"),
	preload("res://Assets/Cistern/skill3.png"),
]

var elapsed := 0.0
var motes: Array[Dictionary] = []
var bg_rect: TextureRect
var ambiance_layer: Control
var menu_layer: Control
var modal_root: Control
var fade_rect: ColorRect
var leaving := false
var collection_tab := 0
enum Book { STAVES, BADGES, GEAR }
var book := Book.STAVES
var selected_gear := 0
var settings_tip: Label

func _ready() -> void:
	layer = 5
	GameManager.training_mode = false
	GameManager.busy = false
	GameManager.modal = false

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	bg_rect = TextureRect.new()
	bg_rect.texture = BG_TEX
	bg_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.position = Vector2.ZERO
	bg_rect.size = Vector2(960, 540)
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg_rect)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.03, 0.06, 0.09, 0.80), Color(0.03, 0.06, 0.09, 0.42), Color(0.03, 0.06, 0.09, 0.0)])
	grad.offsets = PackedFloat32Array([0.0, 0.56, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.0, 0.5)
	gtex.fill_to = Vector2(1.0, 0.5)
	var scrim := TextureRect.new()
	scrim.texture = gtex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.position = Vector2.ZERO
	scrim.size = Vector2(470, 540)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(scrim)

	ambiance_layer = Control.new()
	ambiance_layer.size = Vector2(960, 540)
	ambiance_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ambiance_layer.draw.connect(_draw_ambiance)
	root.add_child(ambiance_layer)
	for i in range(24):
		motes.append({
			"x": randf_range(20.0, 940.0),
			"y": randf_range(20.0, 520.0),
			"vy": randf_range(-14.0, -5.0),
			"vx": randf_range(-4.0, 4.0),
			"r": randf_range(1.1, 2.4),
			"phase": randf() * TAU,
			"gold": randf() > 0.58
		})

	menu_layer = Control.new()
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_layer)

	fade_rect = ColorRect.new()
	fade_rect.color = Color("#081018")
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)

	_build_menu()

func _process(delta: float) -> void:
	elapsed += delta
	for m in motes:
		var mx: float = float(m["x"]) + float(m["vx"]) * delta
		var my: float = float(m["y"]) + float(m["vy"]) * delta
		if my < -10.0:
			my = 550.0
			mx = randf_range(20.0, 940.0)
		m["x"] = mx
		m["y"] = my
	ambiance_layer.queue_redraw()
	if not leaving:
		fade_rect.color.a = clampf(1.0 - elapsed / 0.40, 0.0, 1.0)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and is_instance_valid(modal_root):
		get_viewport().set_input_as_handled()
		_close_modal()

func _draw_ambiance() -> void:
	for m in motes:
		var mx: float = m["x"]
		var my: float = m["y"]
		var mr: float = m["r"]
		var ph: float = m["phase"]
		var p := 0.45 + 0.55 * sin(elapsed * 2.4 + ph)
		var col := Color(0.92, 0.76, 0.48, 0.32 * p) if bool(m["gold"]) else Color(0.48, 0.90, 0.86, 0.30 * p)
		ambiance_layer.draw_circle(Vector2(mx, my), mr * 2.0, Color(col.r, col.g, col.b, col.a * 0.35))
		ambiance_layer.draw_circle(Vector2(mx, my), mr, col)

func _build_menu() -> void:
	for child in menu_layer.get_children():
		menu_layer.remove_child(child)
		child.queue_free()

	# Align the visible glyphs with the left trim of the menu buttons.
	var title_font := FontVariation.new()
	title_font.base_font = FONT
	title_font.spacing_glyph = 5
	var sub_title := caption(menu_layer, "BÜYÜCÜ", Vector2(48, 35), 42, MINT)
	sub_title.add_theme_font_override("font", title_font)
	var main_title := caption(menu_layer, "COCO", Vector2(46, 65), 88, PAPER)
	main_title.add_theme_font_override("font", title_font)
	for label in [sub_title, main_title]:
		label.add_theme_color_override("font_outline_color", Color("#081018"))
		label.add_theme_constant_override("outline_size", 5)
		label.add_theme_constant_override("shadow_offset_y", 3)
		label.add_theme_color_override("font_shadow_color", Color("#070e16"))

	var div := TextureRect.new()
	div.texture = DIVIDER_TEX
	div.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	div.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	div.position = Vector2(48, 148)
	div.size = Vector2(248, 22)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(div)

	var size := Vector2(248, 52)
	var main_mode := _ornate_button(menu_layer, GameManager.tx("Ana Oyun", "Main Game"), Vector2(48, 182), size, Callable())
	var soon := caption(main_mode, GameManager.tx("Yakında", "Coming soon"), Vector2(144, 0), 18, GOLD)
	soon.size = Vector2(82, size.y)
	soon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var story := _ornate_button(menu_layer, GameManager.tx("Hikâye", "Story"), Vector2(48, 242), size, _on_story)
	_ornate_button(menu_layer, GameManager.tx("Antrenman", "Training"), Vector2(48, 302), size, _on_training)
	_ornate_button(menu_layer, GameManager.tx("Koleksiyon", "Collection"), Vector2(48, 362), size, _open_collection)
	_ornate_button(menu_layer, GameManager.tx("Çıkış", "Quit"), Vector2(48, 422), size, _on_quit)
	story.grab_focus(true)

	# Small Square Settings Gear Icon Button (top-right corner, compact!)
	var set_btn := TextureButton.new()
	set_btn.texture_normal = ICON_SETTINGS
	set_btn.texture_hover = ICON_SETTINGS
	set_btn.texture_pressed = ICON_SETTINGS
	set_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	set_btn.ignore_texture_size = true
	set_btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	set_btn.position = Vector2(892, 18)
	set_btn.size = Vector2(48, 46)
	set_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	set_btn.pressed.connect(_open_settings)
	set_btn.mouse_entered.connect(func():
		set_btn.modulate = Color("#bff7eb")
		if is_instance_valid(settings_tip):
			settings_tip.visible = true
	)
	set_btn.mouse_exited.connect(func():
		set_btn.modulate = Color.WHITE
		if is_instance_valid(settings_tip):
			settings_tip.visible = false
	)
	menu_layer.add_child(set_btn)

	settings_tip = caption(menu_layer, GameManager.tx("Ayarlar", "Settings"), Vector2(800, 30), 20, GOLD)
	settings_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	settings_tip.size.x = 84
	settings_tip.add_theme_color_override("font_outline_color", Color("#081018"))
	settings_tip.add_theme_constant_override("outline_size", 4)
	settings_tip.visible = false

	# Subtle footer note
	var ver := caption(menu_layer, GameManager.tx("Türkçe", "English"), Vector2(52, 500), 18, Color("#8aa0aa"))
	ver.add_theme_color_override("font_outline_color", Color("#081018"))
	ver.add_theme_constant_override("outline_size", 3)

func _ornate_button(parent: Node, label_text: String, pos: Vector2, extent: Vector2, fn: Callable) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = BTN_NORMAL
	btn.texture_hover = BTN_HOVER
	btn.texture_pressed = BTN_PRESSED
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_SCALE
	btn.position = pos
	btn.size = extent
	parent.add_child(btn)

	var lbl := caption(btn, label_text, Vector2.ZERO, 26, PAPER)
	lbl.size = extent
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_color_override("font_outline_color", Color("#091118"))
	lbl.add_theme_constant_override("outline_size", 4)
	if not fn.is_valid():
		btn.disabled = true
		btn.focus_mode = Control.FOCUS_NONE
		btn.texture_disabled = BTN_NORMAL
		lbl.position.x = 16
		lbl.size.x = 128
		return btn
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(fn)
	# Blue follows the pointer only. Keyboard navigation uses gold text.
	btn.mouse_entered.connect(func():
		if btn.focus_mode == Control.FOCUS_ALL:
			btn.grab_focus(true)
		lbl.add_theme_color_override("font_color", Color("#c8fff3"))
	)
	btn.mouse_exited.connect(func(): lbl.add_theme_color_override("font_color", PAPER))
	btn.focus_entered.connect(func():
		if btn.has_focus(true) and not btn.is_hovered():
			lbl.add_theme_color_override("font_color", GOLD)
	)
	btn.focus_exited.connect(func():
		if not btn.is_hovered():
			lbl.add_theme_color_override("font_color", PAPER)
	)
	return btn

func _close_icon_button(parent: Node, pos: Vector2) -> TextureButton:
	var btn := TextureButton.new()
	btn.texture_normal = ICON_CLOSE
	btn.texture_hover = ICON_CLOSE
	btn.texture_pressed = ICON_CLOSE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	btn.ignore_texture_size = true
	btn.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	btn.position = pos
	btn.size = Vector2(36, 36)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.mouse_entered.connect(func(): btn.modulate = Color("#ffc8b4"))
	btn.mouse_exited.connect(func(): btn.modulate = Color.WHITE)
	btn.pressed.connect(_close_modal)
	parent.add_child(btn)
	return btn

func _close_modal() -> void:
	if is_instance_valid(modal_root):
		modal_root.hide()
		modal_root.queue_free()
	modal_root = null

func _open_settings() -> void:
	_close_modal()
	modal_root = veil()
	modal_root.z_index = 20
	var p := centered(modal_root, Vector2(540, 336))
	var st := p.get_theme_stylebox("panel") as StyleBoxFlat
	if st:
		st.border_color = GOLD
		st.set_border_width_all(2)

	caption(p, GameManager.tx("SİSTEM", "SYSTEM"), Vector2(26, 16), 17, GOLD)
	caption(p, GameManager.tx("Ayarlar", "Settings"), Vector2(25, 34), 34, PAPER)
	_close_icon_button(p, Vector2(486, 18))

	# Volume section
	caption(p, GameManager.tx("Ses Seviyesi", "Master Volume"), Vector2(26, 98), 22, GOLD)
	var spk := TextureRect.new()
	spk.texture = ICON_SPEAKER
	spk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	spk.position = Vector2(26, 134)
	spk.size = Vector2(28, 28)
	p.add_child(spk)

	var vol_fmt := "%%%d" if GameManager.lang == "tr" else "%d%%"
	var vol_lbl := caption(p, vol_fmt % int(round(GameManager.master_volume * 100.0)), Vector2(448, 132), 24, MINT)
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vol_lbl.size.x = 64

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = GameManager.master_volume
	slider.position = Vector2(66, 136)
	slider.size = Vector2(374, 24)
	var track_bg := StyleBoxFlat.new()
	track_bg.bg_color = Color("#1d323e")
	track_bg.border_color = LINE
	track_bg.set_border_width_all(1)
	track_bg.content_margin_top = 4
	track_bg.content_margin_bottom = 4
	var track_fill := StyleBoxFlat.new()
	track_fill.bg_color = Color("#58b8c8")
	track_fill.content_margin_top = 4
	track_fill.content_margin_bottom = 4
	slider.add_theme_stylebox_override("slider", track_bg)
	slider.add_theme_stylebox_override("grabber_area", track_fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", track_fill)
	slider.value_changed.connect(func(v: float):
		GameManager.set_volume(v)
		vol_lbl.text = ("%%%d" if GameManager.lang == "tr" else "%d%%") % int(round(v * 100.0))
	)
	p.add_child(slider)

	# Language section
	caption(p, GameManager.tx("Oyun Dili", "Language"), Vector2(26, 194), 22, GOLD)
	var tr_btn := action(p, "Türkçe" + (" (Aktif)" if GameManager.lang == "tr" else ""), Vector2(26, 228), Vector2(236, 44), _pick_language.bind("tr"))
	var en_btn := action(p, "English" + (" (Active)" if GameManager.lang == "en" else ""), Vector2(278, 228), Vector2(236, 44), _pick_language.bind("en"))
	if GameManager.lang == "tr":
		var tst := tr_btn.get_theme_stylebox("normal") as StyleBoxFlat
		if tst:
			tst.border_color = GOLD
			tst.set_border_width_all(2)
	else:
		var est := en_btn.get_theme_stylebox("normal") as StyleBoxFlat
		if est:
			est.border_color = GOLD
			est.set_border_width_all(2)

	caption(p, GameManager.tx("Ayarlar otomatik kaydedilir.", "Settings are saved automatically."), Vector2(26, 294), 18, Color("#8aa0aa"))
	var done_btn := action(p, GameManager.tx("Kapat", "Close"), Vector2(382, 282), Vector2(132, 38), _close_modal)
	done_btn.grab_focus()

func _open_collection() -> void:
	_close_modal()
	modal_root = veil()
	modal_root.z_index = 20
	var p := centered(modal_root, Vector2(900, 500))
	var st := p.get_theme_stylebox("panel") as StyleBoxFlat
	if st:
		st.border_color = GOLD
		st.set_border_width_all(2)

	caption(p, "BÜYÜCÜ COCO", Vector2(28, 14), 17, GOLD)
	caption(p, GameManager.tx("Koleksiyon", "Collection"), Vector2(27, 30), 34, PAPER)
	_close_icon_button(p, Vector2(846, 18))

	var books := [GameManager.tx("Asalar", "Staves"), GameManager.tx("Başarımlar", "Achievements"), GameManager.tx("Eşyalar", "Items")]
	for i in books.size():
		var tab := action(p, books[i], Vector2(294 + 177 * i, 22), Vector2(168, 39), choose_book.bind(i))
		tab.disabled = i == book
		tab.add_theme_color_override("font_disabled_color", GOLD)
		if tab.disabled:
			tab.get_theme_stylebox("disabled").border_color = GOLD
	if book == Book.BADGES:
		show_badges(p)
		return
	if book == Book.GEAR:
		show_gear(p)
		return
	var idx := collection_tab
	var accent: Color = GameManager.COLORS[idx]

	for i in GameManager.ELEMENTS.size():
		var tab_x := 28.0 + i * 196.0
		var tab := _ornate_button(p, GameManager.element_name(i) + " " + GameManager.tx("Asası", "Staff"), Vector2(tab_x, 80), Vector2(184, 44), _select_collection_tab.bind(i))
		tab.focus_mode = Control.FOCUS_NONE
		if i == idx:
			var tab_col: Color = GameManager.COLORS[i]
			var bar := ColorRect.new()
			bar.color = tab_col
			bar.position = Vector2(tab_x + 22.0, 125)
			bar.size = Vector2(140, 3)
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(bar)
		else:
			tab.modulate = Color(0.72, 0.76, 0.78)

	var left := plate(p, Vector2(28, 136), Vector2(252, 326), Color("#14242e"))
	var lst := left.get_theme_stylebox("panel") as StyleBoxFlat
	if lst:
		lst.border_color = accent
	icon(left, GameManager.staff_textures[idx], Vector2(18, 16), Vector2(44, 92))
	var qbox := plate(left, Vector2(176, 18), Vector2(58, 58), Color("#0d1820"))
	var qst := qbox.get_theme_stylebox("panel") as StyleBoxFlat
	if qst:
		qst.border_color = GOLD
	var q_tex: Texture2D = SKILL_ICONS[idx]
	icon(qbox, q_tex, Vector2(3, 3), Vector2(52, 52))
	var qkey := caption(left, "Q", Vector2(176, 78), 18, GOLD)
	qkey.size.x = 58
	qkey.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var roles_tr: Array[String] = ["Yakma & Alan Hasarı", "Yavaşlatma & Dondurma", "Ağır Vuruş & Dost Kökler", "İtme & Havaya Kaldırma"]
	var roles_en: Array[String] = ["Burn & Area Damage", "Slow & Freeze", "Heavy Hits & Allied Roots", "Push & Lift"]
	var desc_tr: Array[String] = [
		"Her vuruş düşmanı tutuşturur ve zamanla ek hasar verir. Alev Topu çarptığı yerde patlayarak etraftaki tüm düşmanları yakar.",
		"Vurduğu düşmanın yürüyüşünü, saldırı hızını ve fırlattığı mermileri yavaşlatır. Buz Hapsi hedefi tamamen dondurur.",
		"Tek vuruşta en yüksek hasarı veren asa. İkiz Kök, yanında savaşan ve düşmanlara saldıran iki dost kök çağırır.",
		"Rüzgâr parçası hedefi biraz geri iter. Hortum geçtiği düşmanları havaya kaldırır."
	]
	var desc_en: Array[String] = [
		"Every hit ignites the target for extra damage over time. Fireball explodes on impact and burns every foe around it.",
		"Slows the target's movement, attack speed and the projectiles it fires. Frost Prison freezes the target solid.",
		"The staff with the highest single-hit damage. Twin Roots summons two allied roots that fight by your side.",
		"A wind shard nudges its target back. Tornado lifts enemies in its path."
	]
	caption(left, GameManager.element_name(idx) + " " + GameManager.tx("Asası", "Staff"), Vector2(18, 116), 27, accent)
	caption(left, GameManager.tx(roles_tr[idx], roles_en[idx]), Vector2(18, 150), 18, MINT)
	var div := ColorRect.new()
	div.color = LINE
	div.position = Vector2(18, 180)
	div.size = Vector2(216, 1)
	div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(div)
	# Wrapped description: autowrap + fixed width are set BEFORE adding to the tree,
	# so the label never grows horizontally out of the card.
	var desc := Label.new()
	desc.text = GameManager.tx(desc_tr[idx], desc_en[idx])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.clip_text = true
	desc.custom_minimum_size = Vector2(216, 0)
	desc.position = Vector2(18, 190)
	desc.size = Vector2(216, 128)
	desc.add_theme_font_override("font", FONT)
	desc.add_theme_font_size_override("font_size", 18)
	desc.add_theme_color_override("font_color", PAPER)
	desc.add_theme_constant_override("line_spacing", 2)
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(desc)
	desc.size = Vector2(216, 128)

	var right := plate(p, Vector2(294, 136), Vector2(578, 326), Color("#101c24"))
	caption(right, GameManager.tx("Seviye", "Rank"), Vector2(14, 12), 17, Color("#8aa0aa"))
	var heads: Array[String] = [GameManager.tx("Temel", "Base"), "I", "II", "III"]
	for c in range(4):
		var h := caption(right, heads[c], Vector2(250 + c * 76, 10), 20, GOLD)
		h.size.x = 76
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var head_line := ColorRect.new()
	head_line.color = LINE
	head_line.position = Vector2(10, 38)
	head_line.size = Vector2(558, 1)
	head_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right.add_child(head_line)

	var basic_title := GameManager.tx("Normal Atış", "Basic Cast")
	var basic_meta := GameManager.tx("J / Sol Tık    0.44 sn aralık", "J / Left Click    0.44s interval")
	var q_title := "[Q] " + GameManager.skill_name(idx)
	var basic_rows: Array = []
	var q_rows: Array = []
	var q_meta := ""
	match idx:
		0:
			basic_rows = [
				[GameManager.tx("Anlık hasar", "Direct damage"), "12", "15", "18", "21"],
				[GameManager.tx("Yanma (2 sn)", "Burn (2s)"), "6", "12", "18", "24"],
				[GameManager.tx("Toplam", "Total"), "18", "27", "36", "45"],
			]
			q_meta = GameManager.tx("8 sn bekleme    Alan etkili", "8s cooldown    Area effect")
			q_rows = [
				[GameManager.tx("Patlama hasarı", "Blast damage"), "19", "22", "25", "28"],
				[GameManager.tx("Yanma (3 sn)", "Burn (3s)"), "9", "18", "27", "36"],
				[GameManager.tx("Toplam", "Total"), "28", "40", "52", "64"],
			]
		1:
			basic_rows = [
				[GameManager.tx("Hasar", "Damage"), "11", "14", "17", "20"],
				[GameManager.tx("Yavaşlatma süresi", "Slow duration"), _sec(1.25), _sec(1.5), _sec(1.75), _sec(2.0)],
				[GameManager.tx("Hareket & saldırı yavaşlığı", "Move & attack slow"), _pct(20), _pct(30), _pct(40), _pct(50)],
				[GameManager.tx("Mermi yavaşlatma", "Projectile slow"), _pct(20), _pct(25), _pct(30), _pct(35)],
			]
			q_meta = GameManager.tx("8 sn bekleme", "8s cooldown")
			q_rows = [
				[GameManager.tx("Hasar", "Damage"), "12", "16", "20", "24"],
				[GameManager.tx("Dondurma süresi", "Freeze duration"), _sec(1.25), _sec(1.5), _sec(1.75), _sec(2.0)],
			]
		2:
			basic_rows = [
				[GameManager.tx("Anlık hasar", "Direct damage"), "20", "25", "30", "35"],
			]
			q_meta = GameManager.tx("16 sn bekleme    6 sn süre", "16s cooldown    6s duration")
			q_rows = [
				[GameManager.tx("Kök başı vuruş (1.5 sn)", "Per-root strike (1.5s)"), "4", "8", "12", "16"],
				[GameManager.tx("2 kök toplam (6 sn)", "2 roots total (6s)"), "32", "64", "96", "128"],
			]
		3:
			basic_rows = [[GameManager.tx("Hasar", "Damage"), "13", "16", "19", "22"],
				[GameManager.tx("Geri itme", "Knockback")] + preload("res://Scripts/WindLift.gd").PUSH_PX.map(func(px): return "%d px" % px)]
			q_meta = GameManager.tx("10 sn bekleme", "10s cooldown")
			q_rows = [[GameManager.tx("Havada kalma", "Air time"), _sec(0.5), _sec(0.75), _sec(1), _sec(1.25)]]
	var y := _collection_section(right, basic_title, basic_meta, basic_rows, 48.0, PAPER)
	_collection_section(right, q_title, q_meta, q_rows, y, accent)

	var cost := caption(p, GameManager.tx(
		"Ocak:  İlk asa 5 rün    Asa değişimi 10 rün    Yükseltme 3 / 6 / 9 rün    Q yeteneği 2 rün + 4 kese iksiri",
		"Forge:  First staff 5 runes    Switch 10 runes    Upgrade 3 / 6 / 9 runes    Q skill 2 runes + 4 pouch potions"
	), Vector2(28, 470), 17, Color("#9bb0b8"))
	cost.size.x = 844
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func choose_book(page: Book) -> void:
	book = page
	_open_collection()

func _select_gear(id: int) -> void:
	selected_gear = id
	_open_collection()

func show_gear(p: Panel) -> void:
	var data := GameManager.adventure
	for id in data.ITEMS.size():
		var item: Array = data.ITEMS[id]
		var rarity: Color = data.COLORS[item[2]]
		var pos := Vector2(28 + (id % 3) * 132, 83 + floori(id / 3.0) * 133)
		var slot := action(p, "", pos, Vector2(124, 125), _select_gear.bind(id))
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var normal := slot.get_theme_stylebox("normal") as StyleBoxFlat
		normal.bg_color = INK.lerp(rarity, 0.16 if id == selected_gear else 0.04)
		normal.border_color = GOLD if id == selected_gear else INK.lerp(rarity, 0.45)
		normal.set_border_width_all(3 if id == selected_gear else 1)
		icon(slot, data.artwork(id), Vector2(30, 11), Vector2(64, 64))
		var name_label := bounded_caption(slot, data.title(item[0]), Rect2(5, 76, 114, 43), 19, rarity)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	var gear: Array = data.ITEMS[selected_gear]
	var accent: Color = data.COLORS[gear[2]]
	var card := plate(p, Vector2(432, 83), Vector2(440, 391), Color("#132730"))
	card.get_theme_stylebox("panel").border_color = accent
	var preview := plate(card, Vector2(18, 16), Vector2(94, 94), INK.lerp(accent, 0.08))
	preview.get_theme_stylebox("panel").border_color = accent
	icon(preview, data.artwork(selected_gear), Vector2(6, 6), Vector2(82, 82))
	bounded_caption(card, data.title(gear[0]), Rect2(131, 19, 295, 39), 32, accent)
	caption(card, data.title(data.RARITY[gear[2]]) + " " + data.title(data.SLOTS[gear[1]]).to_lower(), Vector2(133, 59), 22, PAPER)
	var source := bounded_caption(card, data.gear_source(selected_gear), Rect2(19, 116, 402, 48), 20, PAPER)
	source.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for rank in 3:
		var row := plate(card, Vector2(18, 172 + rank * 45), Vector2(404, 39), INK.lerp(accent, 0.04 * rank))
		row.get_theme_stylebox("panel").border_color = Color("#395055")
		var rank_name := GameManager.tx("Temel", "Base") if rank == 0 else "+%d" % rank
		caption(row, rank_name, Vector2(12, 7), 21, GOLD)
		var bonus := bounded_caption(row, data.effect_at_rank(selected_gear, rank), Rect2(89, 5, 302, 29), 22, MINT if rank == 2 else PAPER)
		bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bonus.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var fee := data.costs("refine")
	var tip := GameManager.tx("Eşyayı kuşan ve Ares’e götür. Her kademe için %d rün taşı ve %d kese iksiri gerekir.", "Equip the item and visit Ares. Each upgrade costs %d rune stones and %d spare potion.") % [fee.stones, fee.reserve]
	bounded_caption(card, tip, Rect2(19, 319, 402, 63), 19, MINT)

func show_badges(p: Panel) -> void:
	caption(p, GameManager.tx("Kazanılan rozetler", "Earned badges") + "   %d / %d" % [Badges.earned.size(), Badges.BOOK.size()], Vector2(28, 75), 23, GOLD)
	var i := 0
	for key in Badges.BOOK:
		var info: Array = Badges.BOOK[key]
		var done := Badges.earned.has(key)
		var card := plate(p, Vector2(28 + (i % 3) * 284, 110 + floori(i / 3.0) * 74), Vector2(276, 68), Color("#213831") if done else Color("#15232d"))
		var mark := icon(card, Badges.emblem(key), Vector2(7, 14), Vector2(40, 40))
		mark.modulate = Color.WHITE if done else Color("#788186")
		bounded_caption(card, GameManager.tx(info[0], info[1]), Rect2(53, 4, 189, 23), 22, GOLD if done else PAPER)
		bounded_caption(card, GameManager.tx(info[2], info[3]), Rect2(53, 29, 214, 36), 17, MINT if done else Color("#a1afb4"))
		if done:
			caption(card, "★", Vector2(249, 4), 17, GOLD)
		i += 1

func _collection_section(card: Control, title: String, meta: String, rows: Array, start_y: float, title_col: Color) -> float:
	var y := start_y
	caption(card, title, Vector2(14, y), 21, title_col)
	var m := caption(card, meta, Vector2(250, y + 3), 17, Color("#8aa0aa"))
	m.size.x = 314
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y += 30.0
	for r in range(rows.size()):
		var row: Array = rows[r]
		var stripe := plate(card, Vector2(8, y), Vector2(562, 26), Color("#182c36") if r % 2 == 0 else Color("#12212a"))
		var sst := stripe.get_theme_stylebox("panel") as StyleBoxFlat
		if sst:
			sst.set_border_width_all(0)
		var row_label: String = row[0]
		caption(card, row_label, Vector2(14, y + 2), 18, PAPER)
		for c in range(4):
			var v: String = row[c + 1]
			var cell := caption(card, v, Vector2(250 + c * 76, y + 2), 19, GOLD if c == 3 else Color("#d8e6e0"))
			cell.size.x = 76
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y += 26.0
	return y + 14.0

func _pct(n: int) -> String:
	return ("%%%d" % n) if GameManager.lang == "tr" else ("%d%%" % n)

func _sec(s: float) -> String:
	return GameManager.tx("%.2f sn", "%.2fs") % s

func _pick_language(code: String) -> void:
	GameManager.set_language(code)
	_build_menu()
	_open_settings()

func _select_collection_tab(tab: int) -> void:
	collection_tab = tab
	_open_collection()

func _transition_to(scene_path: String) -> void:
	if leaving:
		return
	leaving = true
	_close_modal()
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.30)
	await tw.finished
	get_tree().change_scene_to_file.call_deferred(scene_path)

func _on_story() -> void:
	GameManager.reset_run()
	_transition_to("res://Scenes/Prologue.tscn")

func _on_training() -> void:
	GameManager.enter_training()
	_transition_to("res://Scenes/TrainingArena.tscn")

func _on_quit() -> void:
	get_tree().quit()
