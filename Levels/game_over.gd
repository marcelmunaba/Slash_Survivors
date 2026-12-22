extends Control

func _ready():
	$Label.text = "Score : " + str(Global.score)
	if Global.submit_score():
		$best.text = "NEW HIGH SCORE!"
		$best.add_theme_color_override("font_color", Color(0.996, 0.796, 0.255))
	else:
		$best.text = "Best : " + str(Global.high_score)
	Global.get_child(0).stop()

#the buttons start disabled so that attack clicks from the run don't press them
func _on_input_delay_timeout():
	$retry.disabled = false
	$exit.disabled = false

func _on_retry_pressed():
	leave("res://Levels/level.tscn")

func _on_exit_pressed():
	leave("res://Levels/main_menu.tscn")

func leave(scene):
	Global.reset()
	Global.restartMusic()
	get_tree().change_scene_to_file(scene)
