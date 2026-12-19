extends CanvasLayer

const CITY := preload("res://Assets/Cistern/city.png")
var wave: ShaderMaterial
var elapsed := 0.0
var image := TextureRect.new()

func _ready() -> void:
	layer = -80
	image.texture = CITY
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	image.modulate = Color("#b9c5c4")
	add_child(image)
	var stage_number: int = get_parent().number
	if stage_number == 1:
		wave = ShaderMaterial.new()
		wave.shader = preload("res://Assets/Cistern/radiation.gdshader")
		wave.set_shader_parameter("daylight",preload("res://Assets/Cinematic/shot_01.png"))
		image.material = wave
	elif stage_number >= 9:
		image.texture = preload("res://Assets/Cinematic/shot_03.png")
		image.modulate = Color("#9ea8b0") if stage_number < 13 else Color("#968eac")

func _process(delta: float) -> void:
	if wave and not GameManager.modal and not GameManager.busy:
		elapsed += delta
		wave.set_shader_parameter("wave",clampf((elapsed-0.5)/5.0,0.0,1.3))
		if elapsed>7.0:
			image.material = null
			wave = null
	var size := get_viewport().get_visible_rect().size
	var camera := get_viewport().get_camera_2d()
	var pan := 0.0
	if camera:
		pan = clampf((camera.get_screen_center_position().x - size.x / 2) * 0.065, 0, size.x * 0.17)
	image.size = Vector2(size.x * 1.17,size.y * 1.07)
	image.position = Vector2(-pan,-size.y*0.035)
