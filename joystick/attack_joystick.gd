extends Control

func _on_tip_pressed() -> void:
	Input.action_press("attack") #Player.gd releases it, so every tap counts
