extends Control

func _ready() -> void:
	$bg.play("default")
	$ColorRect2/Touch.button_pressed = Global.touch_mode
	$BGM/CheckButton.button_pressed = AudioBus.enabled("Music")
	$sfx/CheckButton2.button_pressed = AudioBus.enabled("Sfx")
	setup_volume($BGM/HSlider, $BGM/percentage, "Music")
	setup_volume($sfx/HSlider2, $sfx/percentage2, "Sfx")
	setup_volume($master/HSlider3, $master/percentage3, "Master")
	$full_screen.mouse_entered.connect($full_screen/label.show)
	$full_screen.mouse_exited.connect($full_screen/label.hide)
	$full_screen/label.hide()

func setup_volume(slider: Slider, label: Label, bus: String) -> void:
	AudioBus.connect_slider(slider, bus)
	slider.value_changed.connect(show_percentage.bind(label))
	show_percentage(slider.value, label)

#the sliders go from -40 to 0 decibels
func show_percentage(decibels: float, label: Label) -> void:
	label.text = str(2.5 * (decibels + 40)) + "%"

func _on_button_pressed() -> void:
	$AudioStreamPlayer.play(0.1)
	$button_delay.start()

func _on_button_delay_timeout() -> void:
	get_tree().change_scene_to_file("res://Levels/main_menu.tscn")

func _on_check_button_toggled(button_pressed: bool) -> void:
	AudioBus.set_enabled(button_pressed, "Music")

func _on_check_button_2_toggled(button_pressed: bool) -> void:
	AudioBus.set_enabled(button_pressed, "Sfx")

func _on_full_screen_pressed() -> void:
	match DisplayServer.window_get_mode():
		DisplayServer.WINDOW_MODE_MAXIMIZED, DisplayServer.WINDOW_MODE_WINDOWED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		_:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)

func _on_touch_toggled(button_pressed: bool) -> void:
	Global.touch_mode = button_pressed
