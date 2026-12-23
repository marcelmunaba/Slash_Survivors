extends Control
#shown over the level, which goes on in slow motion

func _ready() -> void:
	$Label.text = "Score : " + str(Global.score)
	if Global.submit_score():
		$best.text = "NEW HIGH SCORE!"
		$best.add_theme_color_override("font_color", Color(1, 0.8, 0.38))
	else:
		$best.text = "Best : " + str(Global.high_score)
	Global.music().stop()
	$input_delay.start(0.5 * Engine.time_scale)
	modulate.a = 0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4 * Engine.time_scale)

#the buttons start disabled so that attack clicks from the run don't press them
func _on_input_delay_timeout() -> void:
	$retry.disabled = false
	$exit.disabled = false

func _on_retry_pressed() -> void:
	leave("res://Levels/level.tscn")

func _on_exit_pressed() -> void:
	leave("res://Levels/main_menu.tscn")
	Global.play_music(Global.MENU_MUSIC) #a new run starts its own

func leave(scene: String) -> void:
	Engine.time_scale = 1
	Global.submit_score() #an enemy that was already dying can still add points
	Global.reset()
	get_tree().change_scene_to_file(scene)
