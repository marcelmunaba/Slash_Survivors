extends Control

func _ready() -> void:
	$bg.play("default")
			
func _on_button_pressed() -> void:
	$AudioStreamPlayer.play(0.1)
	$button_delay.start()
	
func _on_button_delay_timeout() -> void:
	get_tree().change_scene_to_file("res://Levels/main_menu.tscn")
