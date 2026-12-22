extends Control

const ENDLESS_TEXT = "Fight your way through endless waves of enemies and collect as much points as possible."
const NORMAL_TEXT = "A hack and slash mode with objectives and expanding maps. Currently still in development."

var next_scene: String = ""

func _ready() -> void:
	$bg.play("default")
	$high_score.text = "High score : " + str(Global.high_score)
	$high_score.visible = Global.high_score > 0
	$desc.hide()
	$endless.mouse_entered.connect(describe.bind(ENDLESS_TEXT))
	$endless.mouse_exited.connect($desc.hide)
	$normal.mouse_entered.connect(describe.bind(NORMAL_TEXT))
	$normal.mouse_exited.connect($desc.hide)

func describe(text: String) -> void:
	$desc.text = text
	$desc.show()

func _on_button_pressed() -> void:
	leave("res://Levels/main_menu.tscn")

func _on_endless_pressed() -> void:
	Global.before_run = Global.first_run
	leave("res://Levels/info.tscn" if Global.first_run else "res://Levels/loading_menu.tscn")

#waits for the click sound
func leave(scene: String) -> void:
	next_scene = scene
	$AudioStreamPlayer.play(0.1)
	$button_delay.start()

func _on_button_delay_timeout() -> void:
	get_tree().change_scene_to_file(next_scene)
