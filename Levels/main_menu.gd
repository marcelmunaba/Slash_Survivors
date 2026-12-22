extends Control

var next_scene: String = ""

func _ready() -> void:
	$bg.play("default")
	if Global.mobile:
		$start_screen/Label.text = "Tap to start"
	$start_screen.visible = OS.has_feature("web") and not JavaScriptBridge.eval("!!(navigator.userActivation && navigator.userActivation.hasBeenActive)", true)
	if $start_screen.visible:
		check_sound()

#browsers can mute a page until the first click or key press. If so, ask for
#one before showing the menu, so that the menu has music
func check_sound() -> void:
	JavaScriptBridge.eval("window.soundTest = new (window.AudioContext || window.webkitAudioContext)()", true)
	await get_tree().create_timer(0.3).timeout
	var allowed: bool = JavaScriptBridge.eval("soundTest.state === 'running'", true)
	JavaScriptBridge.eval("soundTest.close()", true)
	if allowed:
		$start_screen.hide()
	else:
		$start_screen/Label.show()

#wait for the release, so that the click doesn't also press a button behind the screen
func _input(event: InputEvent) -> void:
	if $start_screen.visible and event.is_released() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch or event is InputEventJoypadButton):
		$start_screen.hide()
		get_viewport().set_input_as_handled()

func _on_button_pressed() -> void:
	leave("res://Levels/mode_select.tscn")

func _on_button_2_pressed() -> void:
	leave("res://Levels/credits.tscn")

func _on_button_3_pressed() -> void:
	leave("")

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
