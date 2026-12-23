extends Control

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	AudioBus.connect_slider($volume, "Master")
	AudioBus.connect_slider($volume2, "Sfx")
	AudioBus.connect_slider($volume3, "Music")

func _process(_delta: float) -> void:
	#the delay keeps the key press that paused the game from also ending the pause
	if visible and $"../pause/delay".is_stopped() and Input.is_action_just_pressed("pause.unpause"):
		$"../.."._on_resume_button_pressed()
