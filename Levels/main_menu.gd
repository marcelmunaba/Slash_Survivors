extends Control

const THROWN_SWORD = preload("res://Levels/thrown_sword.tscn")
const SWORD = Vector2(-72, 33) #where the sword stands, in background pixels from the middle
const INTRO_ZOOM = 5.0 #times the normal size
const THROW_TIME = 0.5 #seconds that the sword flies
const LAND_TIME = 0.7 #seconds that it wobbles in the hill
const INTRO_HOLD = 0.3 #seconds that it stands still before the zoom
const INTRO_TIME = 2.6 #seconds to zoom out

var next_scene: String = ""
var intro: Tween
var sword: ThrownSword #only during the intro
@onready var bg_place: Vector2 = $bg.position
@onready var bg_scale: Vector2 = $bg.scale
@onready var menu: Array[CanvasItem] = [$TextureRect, $Button, $Button2, $Button3, $settings, $info]

func _ready() -> void:
	$bg.play("default")
	if Global.mobile:
		$start_screen/Label.text = "Tap to start"
	if OS.has_feature("web"): #a page can't close itself, quitting would only freeze the game
		$Button3.hide()
	$start_screen.visible = OS.has_feature("web") and not JavaScriptBridge.eval("!!(navigator.userActivation && navigator.userActivation.hasBeenActive)", true)
	if not Global.intro_played: #already in place behind the start screen
		zoom_to_sword(INTRO_ZOOM)
		fade_menu(0)
		sword = THROWN_SWORD.instantiate()
		$bg.add_child(sword)
	if $start_screen.visible:
		check_sound()
	else:
		start_menu()

#browsers can mute a page until the first click or key press. If so, ask for
#one before showing the menu, so that the menu has music
func check_sound() -> void:
	JavaScriptBridge.eval("window.soundTest = new (window.AudioContext || window.webkitAudioContext)()", true)
	await get_tree().create_timer(0.3).timeout
	var allowed: bool = JavaScriptBridge.eval("soundTest.state === 'running'", true)
	JavaScriptBridge.eval("soundTest.close()", true)
	if allowed:
		start_menu()
	else:
		$start_screen/Label.show()

#when the game starts: a sword is thrown into the hill, then it zooms out to the whole background,
#the music starts and the menu appears
func start_menu() -> void:
	$start_screen.hide()
	if Global.intro_played:
		return
	Global.intro_played = true
	intro = create_tween()
	$bg.modulate = Color.BLACK
	intro.tween_property($bg, "modulate", Color.WHITE, 0.4)
	intro.tween_callback($sword_throw.play)
	intro.tween_method(sword.fly, 0.0, 1.0, THROW_TIME)
	intro.tween_callback(sword.land)
	intro.tween_callback($sword_land.play)
	intro.tween_method(shake, 0.0, 1.0, LAND_TIME)
	intro.tween_interval(INTRO_HOLD)
	intro.tween_callback(remove_sword)
	#the zoom shrinks by the same factor every moment, or the end would look slower than the start
	intro.tween_method(func(done: float) -> void: zoom_to_sword(pow(INTRO_ZOOM, 1 - done)), 0.0, 1.0, INTRO_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	intro.tween_callback(start_music)
	intro.tween_method(fade_menu, 0.0, 1.0, 0.5)

#the sword wobbles and the ground shakes a little, in whole background pixels
func shake(done: float) -> void:
	sword.wobble(done)
	zoom_to_sword(INTRO_ZOOM)
	$bg.position.y += roundf(1.4 * cos(done * TAU * 5) * maxf(1 - done * 2, 0)) * $bg.scale.y

#the one in the background takes over
func remove_sword() -> void:
	sword.queue_free()
	sword = null

#at INTRO_ZOOM the sword is in the middle of the screen, at 1 the background is in its normal place
func zoom_to_sword(zoom: float) -> void:
	var focus: Vector2 = SWORD * (1 - 1 / zoom) / (1 - 1 / INTRO_ZOOM)
	$bg.scale = bg_scale * zoom
	$bg.position = bg_place - focus * $bg.scale

#not again if the intro is skipped while the menu appears
func start_music() -> void:
	if not Global.music().playing:
		Global.play_music(Global.MENU_MUSIC)

func fade_menu(amount: float) -> void:
	for item in menu:
		item.modulate.a = amount

func skip_intro() -> void:
	intro.kill()
	$sword_throw.stop()
	$sword_land.stop()
	if sword:
		remove_sword()
	$bg.modulate = Color.WHITE
	zoom_to_sword(1)
	fade_menu(1)
	start_music()

#wait for the release, so that the click doesn't also press a button behind the screen
func _input(event: InputEvent) -> void:
	if $start_screen.visible and event.is_released() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch or event is InputEventJoypadButton):
		start_menu()
		get_viewport().set_input_as_handled()
	#the buttons can't be seen yet, so a click or key only skips the intro
	elif intro and intro.is_running() and not event is InputEventMouseMotion:
		if event.is_pressed():
			skip_intro()
		get_viewport().set_input_as_handled()

func _on_button_pressed() -> void:
	leave("res://Levels/mode_select.tscn")

func _on_button_2_pressed() -> void:
	leave("res://Levels/credits.tscn")

func _on_button_3_pressed() -> void:
	leave("")

func _on_info_pressed() -> void:
	Global.before_run = false
	leave("res://Levels/info.tscn")

func _on_settings_pressed() -> void:
	leave("res://Levels/settings.tscn")

#waits for the click sound. Without a scene the game closes
func leave(scene: String) -> void:
	next_scene = scene
	$button_click.play(0.1)
	$"button delay".start()

func _on_button_delay_timeout() -> void:
	if next_scene == "":
		get_tree().quit()
	else:
		get_tree().change_scene_to_file(next_scene)
