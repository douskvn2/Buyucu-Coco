extends Node

@export var sounds: Dictionary
const CAST := [&"fire", &"ice", &"earth",&"storm"]
const ACTIVE := [&"fire_q", &"ice_q", &"earth_q",&"storm_q"]
enum Layer { DETAIL, ACTION, FOCUS, WARNING }
const VOICES := 7
var players: Array[AudioStreamPlayer2D] = []
var last_play: Dictionary = {}
var clock := 0.0
var duck_left := 0.0
var variation := RandomNumberGenerator.new()

func _ready() -> void:
	for i in range(VOICES):
		var voice := AudioStreamPlayer2D.new()
		voice.max_distance = 3000
		voice.attenuation = 0
		voice.panning_strength = 0.55
		voice.set_meta("layer", Layer.DETAIL)
		add_child(voice)
		players.append(voice)

func _physics_process(delta: float) -> void:
	clock += delta
	duck_left = maxf(0,duck_left-delta)
	for voice in players:
		if voice.playing and voice.get_meta("layer") != Layer.WARNING:
			var target := float(voice.get_meta("gain")) - (6.0 if duck_left>0 else 0.0)
			voice.volume_db = move_toward(voice.volume_db,target,delta*48.0)

func cue(id: StringName, point: Vector2, db := -11.0, radius := 740.0, layer := Layer.ACTION, gap := 0.10) -> void:
	var listener := get_tree().get_first_node_in_group("Player") as Node2D
	if not listener:
		return
	var distance := listener.global_position.distance_to(point)
	if distance>=radius or clock-float(last_play.get(id,-10.0))<gap:
		return
	var free: AudioStreamPlayer2D
	var weakest: AudioStreamPlayer2D
	var details := 0
	var active := 0
	for voice in players:
		if not voice.playing:
			free = voice
			continue
		active += 1
		var priority := int(voice.get_meta("layer"))
		if priority == Layer.DETAIL:
			details += 1
		if priority < layer and (not weakest or priority < int(weakest.get_meta("layer")) or (priority == int(weakest.get_meta("layer")) and voice.volume_db < weakest.volume_db)):
			weakest = voice
	if layer==Layer.DETAIL and (details>=1 or active>=4 or duck_left>0):
		return
	if layer<=Layer.ACTION and active>=VOICES-2:
		free = null
	var channel := free if free else weakest
	if not channel:
		return
	channel.stop()
	var gain := db + linear_to_db(maxf(0.015,1.0-distance/radius))
	channel.global_position = point
	channel.set_meta("layer",layer)
	channel.set_meta("gain",gain)
	channel.volume_db = gain - (6.0 if duck_left>0 and layer!=Layer.WARNING else 0.0)
	channel.pitch_scale = 1.0 if layer==Layer.WARNING else variation.randf_range(0.96,1.045)
	channel.stream = sounds[id]
	channel.play()
	last_play[id] = clock
	if layer==Layer.WARNING:
		duck_left = maxf(duck_left,minf(channel.stream.get_length(),1.50))

func local(id: StringName, db := -11.0, layer := Layer.ACTION) -> void:
	var player := get_tree().get_first_node_in_group("Player") as Node2D
	if player:
		cue(id,player.global_position,db,740.0,layer)
