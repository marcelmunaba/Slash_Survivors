extends Control

var is_pressed = false
	
func _on_timer_timeout():
	print("timer out")
	is_pressed = false


func _on_tip_pressed() -> void:
	is_pressed = true
	$Timer.start()
