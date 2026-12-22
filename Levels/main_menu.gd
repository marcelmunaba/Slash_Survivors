extends Control

var id
func _ready():
	$bg.play("default")
	$high_score.text = "High score : " + str(Global.high_score)
	$high_score.visible = Global.high_score > 0
	$start_screen.visible = OS.has_feature("web") and not JavaScriptBridge.eval("!!(navigator.userActivation && navigator.userActivation.hasBeenActive)", true)
	if $start_screen.visible:
		check_sound()

#browsers can mute a page until the first click or key press. If so, ask for
#one before showing the menu, so that the menu has music
func check_sound():
	JavaScriptBridge.eval("window.soundTest = new (window.AudioContext || window.webkitAudioContext)()", true)
	await get_tree().create_timer(0.3).timeout
	var allowed = JavaScriptBridge.eval("soundTest.state === 'running'", true)
	JavaScriptBridge.eval("soundTest.close()", true)
	if allowed:
		$start_screen.hide()
	else:
		$start_screen/Label.show()

#wait for the release, so that the click doesn't also press a button behind the screen
func _input(event):
	if $start_screen.visible and event.is_released() and (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch or event is InputEventJoypadButton):
		$start_screen.hide()
		get_viewport().set_input_as_handled()
	
func _on_button_pressed():
	$button_click.play(0.1)
	$"button delay".start()
	id = 0 	

func _on_button_2_pressed():
	$button_click.play(0.1)
	$"button delay".start()
	id = 1	

func _on_button_3_pressed():
	$button_click.play(0.1)
	$"button delay".start()
	id = 2	

func _on_settings_pressed():
	$button_click.play(0.1)
	$"button delay".start()
	id = 3 	
	
func _on_button_delay_timeout():
	if id == 0:
		get_tree().change_scene_to_file("res://Levels/mode_select.tscn")
	elif id == 1:
		get_tree().change_scene_to_file("res://Levels/credits.tscn")
	elif id == 2: 
		get_tree().quit()
	elif id == 3:
		get_tree().change_scene_to_file("res://Levels/settings.tscn")
