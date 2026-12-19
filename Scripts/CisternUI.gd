extends CanvasLayer

const INK := Color("#101e28")
const LINE := Color("#887859")
const PAPER := Color("#f0e5c9")
const MINT := Color("#a6d1b9")
const GOLD := Color("#e3b878")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

func plate(parent: Node, pos: Vector2, extent: Vector2, dark := INK) -> Panel:
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = dark
	style.border_color = LINE
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel",style)
	panel.position = pos
	panel.size = extent
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	return panel

func caption(parent: Node, words: String, pos: Vector2, px: int, color := PAPER) -> Label:
	var label := Label.new()
	label.text = words
	label.position = pos
	label.add_theme_font_override("font",FONT)
	label.add_theme_font_size_override("font_size",px)
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

# Size against the shaped text, including line spacing, before displaying it.
func bounded_caption(parent: Control, words: String, area: Rect2, px: int, color: Color) -> Label:
	var label := caption(parent, words, area.position, px, color)
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_constant_override("line_spacing", 0)
	label.size = area.size
	while px > 12 and label.get_line_count() * label.get_line_height() > area.size.y:
		px -= 1
		label.add_theme_font_size_override("font_size", px)
	label.size = area.size
	return label

func action(parent: Node, words: String, pos: Vector2, extent: Vector2, fn: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.position = pos
	button.size = extent
	button.add_theme_font_override("font",FONT)
	button.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#243b41") if state == "normal" else Color("#38514e")
		style.border_color = GOLD if state == "focus" or state == "hover" else LINE
		style.set_border_width_all(2 if state == "focus" else 1)
		style.draw_center = state != "focus"
		button.add_theme_stylebox_override(state,style)
	button.pressed.connect(fn)
	parent.add_child(button)
	return button

func icon(parent: Node, tex: Texture2D, pos: Vector2, extent: Vector2) -> TextureRect:
	var item := TextureRect.new()
	item.texture = tex
	item.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	item.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.position = pos
	item.size = extent
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(item)
	return item

func veil() -> ColorRect:
	var rect := ColorRect.new()
	rect.color = Color(0.035,0.064,0.096,0.85)
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return rect

func centered(parent: Control, extent: Vector2) -> Panel:
	var panel := plate(parent,Vector2.ZERO,extent)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER,Control.PRESET_MODE_KEEP_SIZE)
	return panel
