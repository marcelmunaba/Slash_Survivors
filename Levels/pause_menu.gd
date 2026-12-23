extends Control

const INFO = preload("res://Levels/info.tscn")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	AudioBus.connect_slider($volume, "Master")
	AudioBus.connect_slider($volume2, "Sfx")
	AudioBus.connect_slider($volume3, "Music")

func _process(_delta: float) -> void:
	#the delay keeps the key press that paused the game from also ending the pause
	if visible and $"../pause/delay".is_stopped() and Input.is_action_just_pressed("pause.unpause"):
		$"../.."._on_resume_button_pressed()

#the information page over the paused game. The menu is hidden meanwhile, so that the pause goes on
func _on_info_pressed() -> void:
	var info: Control = INFO.instantiate()
	info.over_game = true
	info.process_mode = PROCESS_MODE_WHEN_PAUSED
	info.closed.connect(show)
	hide()
	get_parent().add_child(info)
