extends "res://Scripts/CisternUI.gd"

var overlay: Control
var toggle_button: Button
var invincibility_button: Button

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	if not GameManager.training_mode:
		toggle_button = action(self, "II", Vector2(902, 70), Vector2(40, 32), open_menu)
		toggle_button.tooltip_text = GameManager.tx("Oyunu durdur (Esc)", "Pause game (Esc)")
		toggle_button.focus_mode = Control.FOCUS_NONE

func _process(_delta: float) -> void:
	if toggle_button:
		toggle_button.visible = not GameManager.modal and not GameManager.busy and overlay == null

func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or GameManager.modal or GameManager.busy:
		return
	get_viewport().set_input_as_handled()
	if overlay:
		resume_game()
	else:
		open_menu()

func open_menu() -> void:
	if overlay or GameManager.modal or GameManager.busy:
		return
	get_tree().paused = true
	overlay = veil()
	var show_invincibility := not GameManager.training_mode and not GameManager.in_spirit
	var extra_height := 60 if show_invincibility else 0
	var panel := centered(overlay, Vector2(376, 244 + extra_height))
	caption(panel, GameManager.tx("Oyun duraklatıldı", "Game paused"), Vector2(28, 15), 32, GOLD)
	caption(panel, GameManager.tx("Ana ses", "Master volume"), Vector2(28, 68), 22)
	var amount := caption(panel, "", Vector2(277, 68), 22, MINT)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.size.x = 70
	var slider := HSlider.new()
	slider.max_value = 100
	slider.step = 1
	slider.value = roundf(GameManager.master_volume * 100)
	slider.position = Vector2(28, 100)
	slider.size = Vector2(320, 24)
	panel.add_child(slider)
	amount.text = "%d%%" % slider.value
	slider.value_changed.connect(func(value: float):
		GameManager.set_volume(value / 100.0)
		amount.text = "%d%%" % value)
	if show_invincibility:
		caption(panel, GameManager.tx("Ölümsüzlük", "Invincibility"), Vector2(28, 145), 24)
		invincibility_button = action(panel, "", Vector2(234, 137), Vector2(114, 40), toggle_invincibility)
		invincibility_button.name = "Invincibility"
		invincibility_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		invincibility_button.tooltip_text = GameManager.tx("Can kaybetmezsin. Ana menüye dönünce kapanır.", "Prevents damage until switched off or you leave this run.")
		refresh_invincibility()
	var resume := action(panel, GameManager.tx("Devam et", "Resume"), Vector2(28, 179 + extra_height), Vector2(152, 42), resume_game)
	action(panel, GameManager.tx("Ana menüye dön", "Main menu"), Vector2(192, 179 + extra_height), Vector2(156, 42), return_to_menu)
	if not GameManager.training_mode:
		caption(panel, GameManager.tx("Menüye dönmek bu koşuyu bitirir.", "Returning to menu ends this run."), Vector2(28, 137 + extra_height), 19)
	resume.grab_focus()

func toggle_invincibility() -> void:
	GameManager.invincible = not GameManager.invincible
	# An earlier hit's grace period must not outlast a quick toggle.
	get_parent().get_node("Player").immunity = 0.0
	refresh_invincibility()

func refresh_invincibility() -> void:
	var enabled := GameManager.invincible
	invincibility_button.text = GameManager.tx("Açık", "On") if enabled else GameManager.tx("Kapalı", "Off")
	var style := invincibility_button.get_theme_stylebox("normal") as StyleBoxFlat
	style.bg_color = Color("#24554f") if enabled else Color("#243b41")
	style.border_color = MINT if enabled else LINE
	invincibility_button.add_theme_color_override("font_color", MINT if enabled else PAPER)

func resume_game() -> void:
	overlay.hide()
	overlay.queue_free()
	overlay = null
	invincibility_button = null
	get_tree().paused = false

func return_to_menu() -> void:
	resume_game()
	GameManager.reset_run()
	get_tree().change_scene_to_file("res://Scenes/MainMenu.tscn")
