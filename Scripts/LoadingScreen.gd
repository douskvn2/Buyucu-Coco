extends CanvasLayer

@export_file("*.tscn") var next_scene := "res://Scenes/MainMenu.tscn"

const BG_TEX := preload("res://Assets/UI/loading_bg.png")
const BAR_BACK_TEX := preload("res://Assets/UI/loading_bar_back.png")
const BAR_FRAME_TEX := preload("res://Assets/UI/loading_bar_frame.png")
const FONT := preload("res://Assets/Fonts/VT323-Regular.ttf")

# Inner trough UV bounds inside the 976x188 cropped ornate bar
const SLOT_X := 0.083
const SLOT_Y := 0.426
const SLOT_W := 0.834
const SLOT_H := 0.308

const TOTAL_LOAD_TIME := 5.00
const FINISH_HOLD := 0.25
const FADE_OUT_TIME := 0.35

const CURVE := [
	[0.00, 0.00],
	[0.68, 0.21],
	[1.18, 0.23],  # 1st subtle stutter (~22%)
	[2.08, 0.56],
	[2.82, 0.59],  # 2nd noticeable pause (~57%)
	[3.60, 0.84],
	[4.28, 0.87],  # 3rd brief hang near end (~86%)
	[5.00, 1.00],
]

const STATUS_STAGES := [
	[0.00, "Büyücü Coco yükleniyor...", "Loading Büyücü Coco..."],
	[0.24, "Rün taşları ve büyüler yükleniyor...", "Loading runestones & spells..."],
	[0.57, "Işıkkemer geçitleri hizalanıyor...", "Aligning Lightarch gates..."],
	[0.84, "Fenerler yakılıyor...", "Lighting the lanterns..."],
	[0.995, "Hazır!", "Ready!"],
]

var elapsed := 0.0
var progress := 0.0
var done_time := -1.0
var transitioning := false
var motes: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []

var bg_rect: TextureRect
var mote_layer: Control
var fill_clip: Control
var fill_layer: Control
var status_label: Label
var percent_label: Label
var fade_rect: ColorRect
var bar_pos := Vector2(187.0, 382.0)
var bar_size := Vector2(586.0, 113.0)

func _ready() -> void:
	layer = 10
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
	grad.colors = PackedColorArray([Color(0.03, 0.06, 0.10, 0.0), Color(0.03, 0.06, 0.10, 0.62), Color(0.02, 0.04, 0.08, 0.86)])
	grad.offsets = PackedFloat32Array([0.0, 0.58, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var vignette := TextureRect.new()
	vignette.texture = gtex
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.position = Vector2(0, 310)
	vignette.size = Vector2(960, 230)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	mote_layer = Control.new()
	mote_layer.size = Vector2(960, 540)
	mote_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mote_layer.draw.connect(_draw_motes)
	root.add_child(mote_layer)
	for i in range(28):
		motes.append({
			"x": randf_range(20.0, 940.0),
			"y": randf_range(20.0, 520.0),
			"vy": randf_range(-18.0, -7.0),
			"vx": randf_range(-6.0, 6.0),
			"r": randf_range(1.2, 2.8),
			"phase": randf() * TAU,
			"cyan": randf() > 0.32
		})

	var bar_back := TextureRect.new()
	bar_back.texture = BAR_BACK_TEX
	bar_back.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bar_back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar_back.position = bar_pos
	bar_back.size = bar_size
	bar_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_back)

	fill_clip = Control.new()
	fill_clip.position = bar_pos + Vector2(bar_size.x * SLOT_X, bar_size.y * SLOT_Y)
	fill_clip.size = Vector2(0.0, bar_size.y * SLOT_H)
	fill_clip.clip_contents = true
	fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill_clip)

	fill_layer = Control.new()
	fill_layer.position = Vector2.ZERO
	fill_layer.size = Vector2(bar_size.x * SLOT_W, bar_size.y * SLOT_H)
	fill_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill_layer.draw.connect(_draw_blue_fill)
	fill_clip.add_child(fill_layer)
	for i in range(18):
		bubbles.append({
			"u": randf(),
			"v": randf(),
			"speed": randf_range(0.06, 0.16),
			"r": randf_range(1.4, 3.0),
			"phase": randf() * TAU
		})

	var bar_frame := TextureRect.new()
	bar_frame.texture = BAR_FRAME_TEX
	bar_frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	bar_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bar_frame.position = bar_pos
	bar_frame.size = bar_size
	bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bar_frame)

	status_label = Label.new()
	status_label.position = Vector2(bar_pos.x + 52.0, bar_pos.y + bar_size.y - 10.0)
	status_label.size = Vector2(400.0, 30.0)
	status_label.add_theme_font_override("font", FONT)
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", Color("#f0e5c9"))
	status_label.add_theme_color_override("font_outline_color", Color("#0a141e"))
	status_label.add_theme_constant_override("outline_size", 5)
	root.add_child(status_label)

	percent_label = Label.new()
	percent_label.position = Vector2(bar_pos.x + bar_size.x - 132.0, bar_pos.y + bar_size.y - 11.0)
	percent_label.size = Vector2(82.0, 30.0)
	percent_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent_label.add_theme_font_override("font", FONT)
	percent_label.add_theme_font_size_override("font_size", 24)
	percent_label.add_theme_color_override("font_color", Color("#8be2ff"))
	percent_label.add_theme_color_override("font_outline_color", Color("#0a141e"))
	percent_label.add_theme_constant_override("outline_size", 5)
	root.add_child(percent_label)

	fade_rect = ColorRect.new()
	fade_rect.color = Color("#081018")
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)

	_update_labels()

func _process(delta: float) -> void:
	elapsed += delta

	# Floating arcane dust motes
	for m in motes:
		var mx: float = float(m["x"]) + float(m["vx"]) * delta
		var my: float = float(m["y"]) + float(m["vy"]) * delta
		if my < -10.0:
			my = 550.0
			mx = randf_range(20.0, 940.0)
		m["x"] = mx
		m["y"] = my
	mote_layer.queue_redraw()

	# Bubbles flowing inside the blue liquid
	for b in bubbles:
		var bu: float = fposmod(float(b["u"]) + float(b["speed"]) * delta, 1.0)
		var bv: float = fposmod(float(b["v"]) - 0.14 * delta, 1.0)
		b["u"] = bu
		b["v"] = bv

	# Evaluate realistic stuttered loading curve (monotonically non-decreasing)
	var target_p := _sample_curve(elapsed)
	progress = maxf(progress, target_p)
	fill_clip.size.x = fill_layer.size.x * clampf(progress, 0.0, 1.0)
	_update_labels()
	fill_layer.queue_redraw()

	# Fade in at start (0.35s)
	if done_time < 0.0:
		fade_rect.color.a = clampf(1.0 - elapsed / 0.35, 0.0, 1.0)
		if progress >= 0.9999:
			progress = 1.0
			done_time = elapsed
	else:
		var since_done := elapsed - done_time
		if since_done > FINISH_HOLD:
			var ft := clampf((since_done - FINISH_HOLD) / FADE_OUT_TIME, 0.0, 1.0)
			fade_rect.color.a = ft
			if ft >= 1.0 and not transitioning:
				transitioning = true
				get_tree().change_scene_to_file.call_deferred(next_scene)

func _sample_curve(t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= TOTAL_LOAD_TIME:
		return 1.0
	for i in range(CURVE.size() - 1):
		var t0: float = CURVE[i][0]
		var p0: float = CURVE[i][1]
		var t1: float = CURVE[i + 1][0]
		var p1: float = CURVE[i + 1][1]
		if t <= t1:
			var u := clampf((t - t0) / maxf(0.001, t1 - t0), 0.0, 1.0)
			# Clean smoothstep inside each segment with zero oscillation/jitter
			var smooth := u * u * (3.0 - 2.0 * u)
			return lerpf(p0, p1, smooth)
	return 1.0

func _update_labels() -> void:
	var txt := GameManager.tx("Büyücü Coco yükleniyor...", "Loading Büyücü Coco...")
	for s in STATUS_STAGES:
		if progress >= float(s[0]):
			txt = GameManager.tx(str(s[1]), str(s[2]))
	status_label.text = txt
	percent_label.text = ("%%%d" if GameManager.lang == "tr" else "%d%%") % int(round(progress * 100.0))

func _draw_motes() -> void:
	for m in motes:
		var mx: float = m["x"]
		var my: float = m["y"]
		var mr: float = m["r"]
		var ph: float = m["phase"]
		var pulse := 0.45 + 0.55 * sin(elapsed * 2.6 + ph)
		var col := Color(0.42, 0.90, 0.98, 0.34 * pulse) if bool(m["cyan"]) else Color(0.89, 0.75, 0.48, 0.28 * pulse)
		mote_layer.draw_circle(Vector2(mx, my), mr * 2.2, Color(col.r, col.g, col.b, col.a * 0.35))
		mote_layer.draw_circle(Vector2(mx, my), mr, col)

func _draw_blue_fill() -> void:
	var w := fill_layer.size.x
	var h := fill_layer.size.y
	var fill_w := w * clampf(progress, 0.0, 1.0)
	if fill_w <= 0.5:
		return

	# Layered glowing arcane blue liquid fill
	fill_layer.draw_rect(Rect2(0.0, 0.0, fill_w, h), Color("#0d3c78"))
	fill_layer.draw_rect(Rect2(0.0, 2.0, fill_w, h - 6.0), Color("#1565b8"))
	fill_layer.draw_rect(Rect2(0.0, 3.0, fill_w, h * 0.55), Color("#2398e6"))
	fill_layer.draw_rect(Rect2(0.0, 3.0, fill_w, h * 0.24), Color("#63d8ff"))
	fill_layer.draw_rect(Rect2(0.0, 4.0, fill_w, 2.5), Color(0.82, 0.96, 1.0, 0.88))
	# Bottom inner depth shadow
	fill_layer.draw_rect(Rect2(0.0, h - 5.0, fill_w, 5.0), Color(0.04, 0.14, 0.32, 0.72))

	# Flowing diagonal energy shimmer bands gliding smoothly through the blue liquid
	var band_spacing := 92.0
	var offset := fposmod(elapsed * 110.0, band_spacing)
	var x := -band_spacing + offset
	while x < fill_w + 40.0:
		var poly := PackedVector2Array([
			Vector2(x, h),
			Vector2(x + 24.0, h),
			Vector2(x + 44.0, 0.0),
			Vector2(x + 20.0, 0.0)
		])
		fill_layer.draw_colored_polygon(poly, Color(0.58, 0.92, 1.0, 0.16))
		x += band_spacing

	# Tiny rising glowing mana bubbles inside the filled portion
	for b in bubbles:
		var bx: float = float(b["u"]) * w
		if bx < fill_w - 4.0:
			var by: float = float(b["v"]) * (h - 6.0) + 3.0
			var br: float = b["r"]
			var ba := 0.35 + 0.35 * sin(elapsed * 4.0 + float(b["phase"]))
			fill_layer.draw_circle(Vector2(bx, by), br, Color(0.76, 0.96, 1.0, ba))

	# Calm luminous leading edge glow at the advancing tip (no rapid flicker)
	var tip_pulse := 0.92 + 0.08 * sin(elapsed * 2.5)
	fill_layer.draw_rect(Rect2(maxf(0.0, fill_w - 14.0), 0.0, minf(14.0, fill_w), h), Color(0.50, 0.90, 1.0, 0.38 * tip_pulse))
	fill_layer.draw_rect(Rect2(maxf(0.0, fill_w - 4.0), 1.0, minf(4.0, fill_w), h - 2.0), Color(0.90, 0.99, 1.0, 0.92 * tip_pulse))

	# Soft completion flash when reaching 100%
	if done_time >= 0.0:
		var flash := clampf(1.0 - (elapsed - done_time) / 0.28, 0.0, 1.0)
		if flash > 0.0:
			fill_layer.draw_rect(Rect2(0.0, 0.0, w, h), Color(0.76, 0.96, 1.0, flash * 0.45))
