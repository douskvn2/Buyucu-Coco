extends Node2D

const DARK := Color("#101921")
const STONE := Color("#354750")
const BRONZE := Color("#966540")
const GOLD := Color("#efbc75")
var kind := ""
var caption := ""
var theme := 0
var tint := Color.WHITE
var npc := -1
var age := 0.0
var lid := 0.0
var reveal := 0.0
var prize: Sprite2D
var marker: Node2D
var hint := Label.new()
var figure: Sprite2D

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	if kind == "Hall":
		hint.free()
		set_process(false)
		return
	if kind == "NPC":
		figure = Sprite2D.new()
		figure.texture = GameManager.adventure.portrait(npc)
		figure.scale = Vector2(1.55,1.55)
		figure.position.y = -49
		add_child(figure)
	if not kind in ["Exit"]:
		marker = preload("res://Scripts/UnreadMarker.gd").new()
		marker.position.y = -120 if npc >= 0 else (-73 if kind in ["Seal","Chest"] else -116)
		add_child(marker)
	hint.add_theme_font_override("font",preload("res://Assets/Fonts/VT323-Regular.ttf"))
	hint.add_theme_font_size_override("font_size",20)
	hint.add_theme_constant_override("outline_size",4)
	hint.add_theme_color_override("font_color",Color("#fff2d6"))
	hint.position = Vector2(-131, -164 if npc >= 0 else (-115 if kind in ["Chest","Seal"] else -154))
	if kind == "Exit":
		hint.position.x += 54
	elif kind == "Chest":
		hint.position.x -= 40
	hint.size = Vector2(262,30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.z_index = 12
	add_child(hint)
	hint.hide()

func near(where: Vector2, radius: float) -> bool:
	var close := global_position.distance_to(where) <= radius
	hint.visible = close or npc >= 0
	hint.text = ("[E] " if close else "") + caption
	return close

func mark() -> void:
	if marker:
		marker.consume()

func open_chest(item: int) -> void:
	hint.hide()
	z_index = 11
	tint = GameManager.adventure.COLORS[GameManager.adventure.ITEMS[item][2]]
	prize = Sprite2D.new()
	prize.texture = GameManager.adventure.artwork(item)
	prize.modulate.a = 0.0
	prize.position = Vector2(0,-30)
	add_child(prize)
	AudioManager.local(&"forge",-13)
	var tween := create_tween()
	tween.tween_property(self,"lid",1.0,0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(AudioManager.local.bind(&"level_complete",-10))
	tween.tween_property(self,"reveal",1.0,0.72).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished

func draw_chest(glow: float) -> void:
	rect(-34,-26,68,26,DARK)
	rect(-30,-23,60,19,BRONZE)
	rect(-28,-17,56,4,Color("#653929"))
	for x in [-25,19]:
		rect(x,-25,6,22,GOLD)
		rect(x+2,-11,2,3,DARK)
	var top := -25 - roundi(19*lid)
	rect(-33,top-13,66,17,DARK)
	rect(-28,top-17,56,5,DARK)
	rect(-29,top-11,58,10,BRONZE)
	rect(-27,top-13,54,3,GOLD)
	for x in [-24,18]:
		rect(x,top-13,6,14,GOLD)
	rect(-8,top-3,16,14,DARK)
	rect(-4,top,8,8,tint)
	if not prize: return
	rect(-29,-25-16*lid,58,17*lid,Color(tint,lid*0.8))
	rect(-25,-25-10*lid,50,12*lid,Color(Color.WHITE,lid*0.7))
	var center := Vector2(-12*reveal,-36-126*reveal+4*sin(age*3))
	prize.position = center
	prize.scale = Vector2.ONE * (0.28 + 0.94*reveal)
	prize.modulate.a = reveal
	for i in 8:
		draw_circle(center,62-i*6,Color(tint,0.078*glow*reveal))
	for i in 18:
		var t := fposmod(age*0.55+i*0.17,1.0)
		var x := center.x + 52*sin(i*2.41+t*0.6)
		var y := center.y + 66 - t*122
		var c := Color(tint.lightened(0.32),sin(PI*t)*reveal)
		rect(roundf(x),roundf(y),3,7,c)
		if i%3==0: rect(roundf(x)-2,roundf(y)+2,7,3,c)

func _process(delta: float) -> void:
	age += delta
	if figure:
		figure.position.y = -49 + roundf(sin(2.6*age))
	else:
		queue_redraw()

func rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func _draw() -> void:
	if kind == "Hall":
		draw_hall()
		return
	var glow := 0.77 + 0.18*sin(3.0*age)
	if kind == "NPC":
		return
	if kind == "Chest":
		draw_chest(glow)
		return
	if kind == "Seal":
		draw_circle(Vector2(0,-32),30,Color(tint,glow*0.25))
		for y in range(-5,6):
			var width := 6-absi(y)
			rect(-width*3,-32+y*4,width*6,4,tint)
			if width>2:
				rect(-(width-2)*3,-32+y*4,(width-2)*6,4,DARK)
		rect(-2,-40,4,18,Color.WHITE)
		return
	for i in 5:
		rect(-39+i*6,-75-i*6,78-i*12,75+i*6,DARK)
	for i in 5:
		rect(-29+i*5,-67-i*5,58-i*10,67+i*5,Color(tint,0.06))
	for side in [-1,1]:
		for y in 5:
			rect(side*34-6,-14*(y+1),12,12,STONE)
		for i in 4:
			rect(side*(31-i*6)-6,-77-i*6,12,8,BRONZE)
		rect(side*32-9,-9,18,9,BRONZE)
		rect(side*29-2,-68,4,65,Color(tint,glow))
	rect(-7,-103,14,15,GOLD)
	rect(-4,-100,8,9,tint)
	for i in range(7):
		var t := fposmod(age*0.45+i*0.27,1.0)
		rect(roundf(21*sin(i*4.0+t)),-9-floorf(68*t),3,5,Color(tint,sin(PI*t)))

func draw_hall() -> void:
	var town := theme == 4
	var width := 960 if town else 1920
	rect(-64,-256,width+128,1000,DARK)
	for x in range(0,width,192):
		rect(x+4,32,184,460,Color("#1c2932"))
		rect(x+22,94,148,330,DARK)
		rect(x+38,72,116,24,DARK)
		rect(x+56,58,80,18,DARK)
		rect(x+28,110,134,290,Color(tint,0.07))
		for y in range(122,400,52):
			rect(x+30,y,130,4,DARK)
		for dx in [48,90,138]:
			rect(x+dx,98,6,310,DARK)
		for y in range(-96,520,38):
			rect(x-11,y,22,35,STONE)
			rect(x-9,y,4,35,Color(tint,0.18))
		rect(x-16,84,32,10,BRONZE)
		var lamp := Vector2(x+96,175)
		for radius in [100,70,42,22]:
			draw_circle(lamp,radius,Color(tint,0.048))
		rect(x+94,60,4,106,BRONZE)
		rect(x+86,158,20,32,DARK)
		rect(x+90,163,12,21,tint)
		rect(x+94,165,4,16,Color.WHITE)
		if town:
			if x == 192 and GameManager.adventure.state.cured:
				for offset in [65,123]:
					draw_circle(Vector2(x+offset,190),26,Color(GOLD,0.22))
					rect(x+offset,190,6,25,Color("#f5e4b3"))
					rect(x+offset,180,5,10,Color("#ffb74d"))
					rect(x+offset+1,183,3,6,Color.WHITE)
			rect(x+18,222,158,10,BRONZE)
			for strip in 10:
				rect(x+18+strip*16,232,16,30 if strip%2 else 36,Color("#713d39") if strip%2 else Color("#bb8356"))
			rect(x+17,386,158,62,Color("#442f2a"))
			rect(x+14,382,164,8,BRONZE)
			for i in 6:
				rect(x+30+i*21,361+i%3*3,12,21-i%3*3,Color("#658a80") if i%2 else BRONZE)
				rect(x+33+i*21,356+i%3*3,6,7,GOLD)
		elif theme == 0:
			for i in 4:
				draw_texture_rect(preload("res://Assets/Cistern/vine.png"),Rect2(x+18+i*34,44,22,84+i%3*46),false,Color("#749461"))
		elif theme == 2:
			for i in 5:
				var h := 48 + i*13
				var base := x+16+i*32
				draw_colored_polygon(PackedVector2Array([Vector2(base,448), Vector2(base+23,448-h),Vector2(base+28,448)]),Color(tint,0.32))
				rect(base+19,464-h,3,h-18,Color(tint,0.6))
		elif theme == 3:
			for i in 3:
				rect(x+24+i*50,230,42,171,DARK)
				rect(x+28+i*50,253,34,143,Color(tint,0.23))
				rect(x+31+i*50,253,4,140,Color(tint,0.4))
		else:
			for i in 3:
				rect(x+28+i*47,276,42,130,STONE)
				rect(x+33+i*47,282,32,120,DARK)
				rect(x+46+i*47,310,6,34,BRONZE)
				rect(x+39+i*47,320,20,4,BRONZE)
