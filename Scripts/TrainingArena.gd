extends Node2D

const WORLD_WIDTH := 1856
const BG_TEX := preload("res://Assets/UI/training_bg.png")
const ICON_CLOSE := preload("res://Assets/UI/icon_close.png")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")
const SKILL_ICONS := [
	preload("res://Assets/Cistern/skill0.png"),
	preload("res://Assets/Cistern/skill1.png"),
	preload("res://Assets/Cistern/skill2.png"),
	preload("res://Assets/Cistern/skill3.png"),
]

const INK := Color("#101e28")
const LINE := Color("#887859")
const PAPER := Color("#f0e5c9")
const MINT := Color("#a6d1b9")
const GOLD := Color("#e3b878")

const DPS_RESET_IDLE := 4.0

@onready var player: CharacterBody2D = $Player
var forge_node: Node2D
var bg_image: TextureRect
var hud_layer: CanvasLayer
var modal_sheet: Control

var combat_active := false
var combat_elapsed := 0.0
var idle_since_hit := 0.0
var total_damage := 0.0
var last_hit := 0.0
var last_hit_burn := false

var dps_value_lbl: Label
var total_lbl: Label
var last_lbl: Label
var time_lbl: Label
var staff_lbl: Label
var reset_bar_fill: ColorRect
var toast_panel: Panel
var toast_lbl: Label
var toast_ttl := 0.0

var pause_menu := preload("res://Scripts/PauseMenu.gd").new()

func _ready() -> void:
	set_meta("world_width", WORLD_WIDTH)
	GameManager.enter_training()
	add_child(pause_menu)
	$Player/Camera2D.limit_right = WORLD_WIDTH
	$Player/Camera2D.reset_smoothing()

	_setup_backdrop()
	_setup_world_objects()
	_setup_hud()
	_show_toast(GameManager.tx(
		"Antrenman Alanı    E: Ücretsiz Asa Ocağı    J / Sol Tık: Büyü    Q: Yetenek    R: DPS Sıfırla",
		"Training Grounds    E: Free Staff Forge    J / Left Click: Cast    Q: Skill    R: Reset DPS"
	), 6.5)

func _setup_backdrop() -> void:
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -80
	add_child(bg_layer)
	bg_image = TextureRect.new()
	bg_image.texture = BG_TEX
	bg_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bg_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_image.size = Vector2(1134, 578)
	bg_image.modulate = Color("#c8d4d4")
	bg_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_image)

func _setup_world_objects() -> void:
	# Warm lanterns along the spacious hall
	for lx in [96.0, 448.0, 912.0, 1440.0, 1744.0]:
		var lamp: Node2D = preload("res://Scripts/Fixture.gd").new()
		lamp.position = Vector2(lx, 448.0)
		lamp.z_index = -1
		add_child(lamp)

	# Free Training Staff Forge near spawn
	forge_node = preload("res://Scripts/Fixture.gd").new()
	forge_node.set("forge", true)
	forge_node.position = Vector2(224.0, 448.0)
	forge_node.z_index = -1
	add_child(forge_node)
	_world_sign(forge_node, GameManager.tx("[E] Asa Ocağı (Ücretsiz)", "[E] Staff Forge (Free)"), Vector2(-150, -112), GOLD)

	# Zone 1: Solo Immortal Training Dummy
	var solo: Node2D = preload("res://Scripts/TrainingDummy.gd").new()
	solo.position = Vector2(680.0, 448.0)
	solo.connect("damaged", _on_dummy_damaged)
	add_child(solo)
	_world_sign(self, GameManager.tx("TEKLİ KUKLA", "SINGLE DUMMY"), Vector2(530, 322), MINT)

	# Zone 2: Cluster of 3 Immortal Dummies (spaced 56px apart so Fireball 149px AoE hits all 3 even from the side!)
	for dx in [1156.0, 1212.0, 1268.0]:
		var d: Node2D = preload("res://Scripts/TrainingDummy.gd").new()
		d.position = Vector2(dx, 448.0)
		d.connect("damaged", _on_dummy_damaged)
		add_child(d)
	_world_sign(self, GameManager.tx("ÜÇLÜ KUKLA", "TRIO DUMMIES"), Vector2(1062, 322), GOLD)

func _world_sign(parent: Node, text: String, pos: Vector2, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.size = Vector2(300, 28)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", INK)
	lbl.add_theme_constant_override("outline_size", 5)
	parent.add_child(lbl)

func _make_plate(parent: Node, pos: Vector2, extent: Vector2, dark := INK, border := LINE) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = dark
	style.border_color = border
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = pos
	panel.size = extent
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

func _make_label(parent: Node, text: String, pos: Vector2, px: int, col := PAPER) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_override("font", FONT)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", col)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(lbl)
	return lbl

func _make_button(parent: Node, text: String, pos: Vector2, extent: Vector2, fn: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = extent
	btn.add_theme_font_override("font", FONT)
	btn.add_theme_font_size_override("font_size", 22)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var st := StyleBoxFlat.new()
		st.bg_color = Color("#243b41") if state == "normal" else Color("#38514e")
		st.border_color = GOLD if state == "focus" or state == "hover" else LINE
		st.set_border_width_all(2 if state == "focus" else 1)
		st.draw_center = state != "focus"
		btn.add_theme_stylebox_override(state, st)
	btn.pressed.connect(fn)
	parent.add_child(btn)
	return btn

func _setup_hud() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.layer = 8
	add_child(hud_layer)

	# Pause control and equipped staff
	var top_left := _make_plate(hud_layer, Vector2(16, 12), Vector2(326, 50), Color("#13232cf0"))
	var pause_button := _make_button(top_left, "II", Vector2(7, 6), Vector2(38, 38), pause_menu.open_menu)
	pause_button.focus_mode = Control.FOCUS_NONE
	pause_button.tooltip_text = GameManager.tx("Oyunu durdur (Esc)", "Pause game (Esc)")

	_make_label(top_left, GameManager.tx("ANTRENMAN", "TRAINING"), Vector2(54, 10), 26, GOLD)
	staff_lbl = _make_label(top_left, "", Vector2(182, 12), 22, MINT)

	# Top-Right: Live Auto-Resetting RPG DPS Meter!
	var dps_box := _make_plate(hud_layer, Vector2(664, 12), Vector2(280, 126), Color("#101e28f2"), GOLD)
	_make_label(dps_box, GameManager.tx("HASAR SAYACI", "DPS METER"), Vector2(14, 8), 18, GOLD)
	time_lbl = _make_label(dps_box, "0.0 sn", Vector2(186, 8), 18, Color("#8aa0aa"))
	time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	time_lbl.size.x = 80

	dps_value_lbl = _make_label(dps_box, "0.0 DPS", Vector2(14, 28), 34, Color("#8be2ff"))
	total_lbl = _make_label(dps_box, "", Vector2(14, 68), 20, PAPER)
	last_lbl = _make_label(dps_box, "", Vector2(14, 92), 19, MINT)

	var reset_hint := _make_label(dps_box, GameManager.tx("R: Sıfırla", "R: Reset"), Vector2(188, 92), 17, Color("#8aa0aa"))
	reset_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reset_hint.size.x = 78

	# Auto-reset countdown progress bar along bottom edge of DPS meter
	var bar_bg := ColorRect.new()
	bar_bg.color = Color("#1e313c")
	bar_bg.position = Vector2(2, 120)
	bar_bg.size = Vector2(276, 4)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dps_box.add_child(bar_bg)
	reset_bar_fill = ColorRect.new()
	reset_bar_fill.color = Color("#5fd4ff")
	reset_bar_fill.position = Vector2.ZERO
	reset_bar_fill.size = Vector2(0, 4)
	reset_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(reset_bar_fill)

	# Bottom-Left: Native Q Skill Slot (same as main game!)
	var slot: Control = preload("res://Scripts/SkillSlot.gd").new()
	slot.position = Vector2(16, 446)
	hud_layer.add_child(slot)

	# Bottom Center: Toast bar
	toast_panel = _make_plate(hud_layer, Vector2(92, 476), Vector2(776, 42))
	toast_lbl = _make_label(toast_panel, "", Vector2.ZERO, 21, PAPER)
	toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_lbl.size = toast_panel.size

	GameManager.changed.connect(_refresh_hud)
	_refresh_hud()
	_refresh_dps_ui()

func _refresh_hud() -> void:
	if not is_instance_valid(staff_lbl) or GameManager.element < 0:
		return
	var rank_names: Array[String] = [GameManager.tx("Temel", "Base"), "I", "II", "III"]
	var elem_col: Color = GameManager.COLORS[GameManager.element]
	staff_lbl.text = "%s    %s" % [GameManager.element_name(GameManager.element), rank_names[GameManager.rank_value]]
	staff_lbl.add_theme_color_override("font_color", elem_col)

func _show_toast(words: String, duration := 3.5) -> void:
	toast_lbl.text = words
	toast_panel.visible = true
	toast_ttl = duration

func _process(delta: float) -> void:
	# Smooth parallax backdrop matching Backdrop.gd
	var size := get_viewport().get_visible_rect().size
	var cam := get_viewport().get_camera_2d()
	var pan := 0.0
	if cam:
		pan = clampf((cam.get_screen_center_position().x - size.x * 0.5) * 0.08, 0.0, size.x * 0.17)
	bg_image.size = Vector2(size.x * 1.18, size.y * 1.07)
	bg_image.position = Vector2(-pan, -size.y * 0.035)

	if not GameManager.modal:
		toast_ttl = maxf(0.0, toast_ttl - delta)
	toast_panel.visible = toast_ttl > 0.0 and modal_sheet == null

	# DPS Meter timer & auto-reset after 4.0s of no damage
	if combat_active and not GameManager.modal:
		combat_elapsed += delta
		idle_since_hit += delta
		if idle_since_hit >= DPS_RESET_IDLE:
			_reset_dps()
		else:
			_refresh_dps_ui()

	if GameManager.modal or GameManager.busy:
		return

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if is_instance_valid(modal_sheet):
			_close_modal()
		else:
			pause_menu.open_menu()
	elif event.is_action_pressed("Interact"):
		if is_instance_valid(modal_sheet):
			get_viewport().set_input_as_handled()
			_close_modal()
		elif not GameManager.modal and not GameManager.busy and is_instance_valid(forge_node) and player.position.distance_to(forge_node.position) < 145.0:
			get_viewport().set_input_as_handled()
			_open_training_forge()
	elif event is InputEventKey and event.pressed and not event.echo and not GameManager.modal:
		var ke := event as InputEventKey
		if ke.physical_keycode == KEY_R:
			_reset_dps()
			_show_toast(GameManager.tx("Hasar sayacı sıfırlandı.", "DPS meter reset."), 1.8)

func _on_dummy_damaged(amount: float, _element: int, is_burn: bool) -> void:
	if not combat_active:
		combat_active = true
		combat_elapsed = 0.0
		total_damage = 0.0
	idle_since_hit = 0.0
	total_damage += amount
	last_hit = amount
	last_hit_burn = is_burn
	_refresh_dps_ui()

func _reset_dps() -> void:
	combat_active = false
	combat_elapsed = 0.0
	idle_since_hit = 0.0
	total_damage = 0.0
	last_hit = 0.0
	last_hit_burn = false
	_refresh_dps_ui()

func _refresh_dps_ui() -> void:
	if not is_instance_valid(dps_value_lbl):
		return
	var active_dur := maxf(1.0, combat_elapsed) if combat_active else 1.0
	var dps := (total_damage / active_dur) if combat_active else 0.0
	dps_value_lbl.text = "%.1f DPS" % dps
	var unit := GameManager.tx("sn", "s")
	time_lbl.text = "%.1f %s" % [combat_elapsed, unit]
	total_lbl.text = GameManager.tx("Toplam Hasar:  %.1f", "Total Damage:  %.1f") % total_damage
	var tag := GameManager.tx(" (Yanma)", " (Burn)") if last_hit_burn else ""
	last_lbl.text = GameManager.tx("Son Vuruş:  %.1f%s", "Last Hit:  %.1f%s") % [last_hit, tag]
	var remain_ratio := clampf(1.0 - idle_since_hit / DPS_RESET_IDLE, 0.0, 1.0) if combat_active else 0.0
	reset_bar_fill.size.x = 276.0 * remain_ratio

func _close_modal() -> void:
	if is_instance_valid(modal_sheet):
		modal_sheet.hide()
		modal_sheet.queue_free()
	modal_sheet = null
	GameManager.modal = false
	if is_instance_valid(player):
		player.set("cooldown", maxf(float(player.get("cooldown")), 0.22))

func _clear_training_effects() -> void:
	for foe in get_tree().get_nodes_in_group("foes"):
		if foe.has_method("clear_effects"):
			foe.clear_effects()
	for s in get_tree().get_nodes_in_group("summons"):
		s.queue_free()

func _open_training_forge() -> void:
	forge_node.mark_used()
	_close_modal()
	GameManager.modal = true
	modal_sheet = ColorRect.new()
	modal_sheet.color = Color(0.035, 0.064, 0.096, 0.82)
	modal_sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(modal_sheet)

	var p := _make_plate(modal_sheet, Vector2.ZERO, Vector2(760, 296), INK, GOLD)
	p.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)

	_make_label(p, GameManager.tx("ANTRENMAN OCAĞI    ÜCRETSİZ", "TRAINING FORGE    FREE"), Vector2(24, 14), 18, GOLD)
	_make_label(p, GameManager.tx("İstediğin asayı anında kuşan", "Equip any staff instantly"), Vector2(23, 34), 34, PAPER)

	var cls := TextureButton.new()
	cls.texture_normal = ICON_CLOSE
	cls.texture_hover = ICON_CLOSE
	cls.texture_pressed = ICON_CLOSE
	cls.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	cls.ignore_texture_size = true
	cls.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	cls.position = Vector2(706, 18)
	cls.size = Vector2(36, 36)
	cls.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cls.pressed.connect(_close_modal)
	p.add_child(cls)

	var cur_e := GameManager.element
	for i in GameManager.ELEMENTS.size():
		var chosen := i == cur_e
		var elem_col: Color = GameManager.COLORS[i]
		var border_col: Color = elem_col if chosen else LINE
		var card := _make_plate(p, Vector2(18 + i * 183, 88), Vector2(176, 134), Color("#1c323a") if chosen else Color("#152530"), border_col)
		var st_icon := TextureRect.new()
		st_icon.texture = GameManager.staff_textures[i]
		st_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		st_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		st_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		st_icon.position = Vector2(14, 12)
		st_icon.size = Vector2(30, 60)
		card.add_child(st_icon)

		var q_icon := TextureRect.new()
		var q_tex: Texture2D = SKILL_ICONS[i]
		q_icon.texture = q_tex
		q_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		q_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		q_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		q_icon.position = Vector2(125, 16)
		q_icon.size = Vector2(44, 44)
		card.add_child(q_icon)

		_make_label(card, GameManager.element_name(i), Vector2(46, 24), 22, elem_col)
		var btn_txt := GameManager.tx("Kuşanıldı", "Equipped") if chosen else GameManager.tx("Kuşan", "Equip")
		var btn := _make_button(card, btn_txt, Vector2(14, 82), Vector2(148, 38), _pick_training_staff.bind(i))
		btn.add_theme_font_size_override("font_size", 21)
		btn.disabled = chosen

	# Rank switcher for testing exact Base / I / II / III damage & effects
	_make_label(p, GameManager.tx("Seviye test et:", "Test Rank:"), Vector2(24, 242), 20, MINT)
	var rank_labels: Array[String] = [GameManager.tx("Temel", "Base"), "I", "II", "III"]
	var cur_rank := GameManager.rank_value
	for r in range(4):
		var rbtn := _make_button(p, rank_labels[r], Vector2(158 + r * 86, 236), Vector2(78, 36), _pick_training_rank.bind(r))
		rbtn.add_theme_font_size_override("font_size", 20)
		rbtn.focus_mode = Control.FOCUS_NONE
		if r == cur_rank:
			var rst := rbtn.get_theme_stylebox("normal") as StyleBoxFlat
			if rst:
				rst.bg_color = Color("#345a5c")
				rst.border_color = GOLD
				rst.set_border_width_all(2)
			rbtn.add_theme_color_override("font_color", GOLD)

	var close_btn := _make_button(p, GameManager.tx("Kapat", "Close"), Vector2(588, 236), Vector2(148, 38), _close_modal)
	close_btn.grab_focus()

func _pick_training_staff(choice: int) -> void:
	GameManager.equip_training_staff(choice, GameManager.rank_value)
	_clear_training_effects()
	_reset_dps()
	_close_modal()
	var rnames: Array[String] = [GameManager.tx("Temel", "Base"), "Seviye I", "Seviye II", "Seviye III"]
	var rnames_en: Array[String] = ["Base", "Rank I", "Rank II", "Rank III"]
	var rtxt: String = rnames_en[GameManager.rank_value] if GameManager.lang == "en" else rnames[GameManager.rank_value]
	_show_toast(GameManager.tx("%s asası (%s) kuşanıldı!", "%s Staff (%s) equipped!") % [GameManager.element_name(choice), rtxt], 2.8)

func _pick_training_rank(rank: int) -> void:
	GameManager.set_training_rank(rank)
	_clear_training_effects()
	_reset_dps()
	_open_training_forge()
	var rnames: Array[String] = [GameManager.tx("Temel", "Base"), "Seviye I", "Seviye II", "Seviye III"]
	var rnames_en: Array[String] = ["Base", "Rank I", "Rank II", "Rank III"]
	var rtxt: String = rnames_en[rank] if GameManager.lang == "en" else rnames[rank]
	_show_toast(GameManager.tx("%s seçildi!", "%s selected!") % rtxt, 2.0)
