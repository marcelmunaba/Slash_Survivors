extends Node
#Runs the level: starts it, pauses it and ends it. Spawning is in spawner.gd, the display in hud.gd

const JOYSTICK = preload("res://joystick/virtual_joystick.tscn")
const ATTACK_JOYSTICK = preload("res://joystick/attack_joystick.tscn")
const GAME_OVER = preload("res://Levels/game_over.tscn")
const DeathShade = preload("res://Levels/death_shade.gd")
const SLOW = 0.3 #speed of the game while the player dies

var dying: bool = false
var touch_controls: Array[Control] = []
@onready var player: Player = $ysort/Player

func _ready() -> void:
	Global.play_music(Global.RUN_MUSIC)
	$CanvasLayer/pause_menu/enable_touch/Touch.button_pressed = Global.touch_mode
	$game_loaded.play()
	$ysort/campfire.play()
	$ysort/campfire2.play()
	for i in 4:
		$ysort/flags.get_child(i).play_flag(i + 1)
	if Global.opening:
		Global.opening = false
		$opening_scene.play()

func _process(_delta: float) -> void:
	if dying:
		return
	if Input.is_action_just_pressed("pause.unpause"):
		_on_pause_pressed()
		$CanvasLayer/pause/delay.start()
	if Global.health <= 0:
		die()

#the game slows down and gets dark around the player, then the game over screen appears over it
func die() -> void:
	dying = true
	Input.action_release("attack")
	$CanvasLayer.hide()
	player.die()
	$spawner.stop()
	$map_events.stop()
	for enemy in $ysort.get_children():
		if enemy is Enemy:
			enemy.step_back()
	Engine.time_scale = SLOW
	var layer: CanvasLayer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var shade: DeathShade = DeathShade.new()
	shade.player = player
	layer.add_child(shade)
	var camera: Camera2D = $ysort/Player/Camera2D
	var tween: Tween = create_tween().set_parallel().set_speed_scale(1 / SLOW) #in real seconds
	tween.tween_property(shade, "amount", 1.0, 1.8)
	tween.tween_property(camera, "zoom", Vector2(1.7, 1.7), 1.8).set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "offset", Vector2(0, -115), 1.8).set_trans(Tween.TRANS_SINE) #leaves room for the text above him
	tween.tween_property(Global.music(), "pitch_scale", 0.6, 1.8)
	await tween.finished
	layer.add_child(GAME_OVER.instantiate())

func add_touch_controls() -> void:
	for scene: PackedScene in [JOYSTICK, ATTACK_JOYSTICK]:
		var controls: Control = scene.instantiate()
		$CanvasLayer.add_child(controls)
		$CanvasLayer.move_child(controls, 0) #behind the pause menu
		touch_controls.append(controls)

func remove_touch_controls() -> void:
	for controls in touch_controls:
		controls.hide()
		controls.queue_free()
	touch_controls.clear()

func _on_pause_pressed() -> void:
	$CanvasLayer/pause_menu/resume_button.disabled = false
	$CanvasLayer/pause_menu.show()
	$CanvasLayer/pause.hide()
	get_tree().paused = true

func _on_resume_button_pressed() -> void:
	$CanvasLayer/pause_menu/resume_button.disabled = true
	$CanvasLayer/pause_menu.hide()
	$CanvasLayer/pause.show()
	get_tree().paused = false

func _on_quit_button_pressed() -> void:
	Global.submit_score()
	Global.play_music(Global.MENU_MUSIC)
	Global.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/main_menu.tscn")

func _on_touch_toggled(button_pressed: bool) -> void:
	Global.touch_mode = button_pressed #keep the choice for the next run
	if button_pressed:
		add_touch_controls()
	else:
		remove_touch_controls()
