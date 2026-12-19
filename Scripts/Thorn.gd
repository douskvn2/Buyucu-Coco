extends Node2D

@export var ceiling := false
@export var period := 3.4
@export var offset := 0.0
@export var reach := 132.0
var elapsed := 0.0
var extension := 0.0
var warning := false
const THORN := preload("res://Assets/Cistern/thorn.png")

func _physics_process(delta: float) -> void:
	if GameManager.modal or GameManager.busy:
		return
	elapsed += delta
	var phase := fposmod(elapsed + offset, period) / period
	var was_warning := warning
	warning = phase >= 0.36 and phase < 0.56
	if warning and not was_warning and not GameManager.in_spirit:
		AudioManager.cue(&"thorn",global_position,-19,285,AudioManager.Layer.ACTION,0.30)
	extension = clampf((phase - 0.56) / 0.09, 0, 1) * clampf((0.92 - phase) / 0.13, 0, 1)
	var player := get_tree().get_first_node_in_group("Player") as CharacterBody2D
	if player and not GameManager.in_spirit and extension > 0.16:
		var top := global_position.y if ceiling else global_position.y - reach * extension
		var end := global_position.y + reach * extension if ceiling else global_position.y
		if absf(global_position.x - player.global_position.x) < 34 and player.global_position.y > top + 3 and player.global_position.y - 63 < end:
			player.take_hit()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, PI if ceiling else 0.0)
	draw_rect(Rect2(-20,-6,40,8),Color("#362b39"))
	draw_rect(Rect2(-16,-8,32,4),Color("#f4b784") if warning else Color("#a36a63"))
	if warning:
		for i in range(3):
			draw_rect(Rect2(-10+i*9,-14-fposmod(elapsed*36+i*4,18),3,4),Color("#f2b88d"))
	var height := maxf(9,reach*extension)
	draw_texture_rect(THORN, Rect2(-19,-height,38,height),false)
