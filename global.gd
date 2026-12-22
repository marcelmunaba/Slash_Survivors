extends Node
#The state of the current run, the high score and the music. Kept while the scenes change

signal stats_changed #health, energy, score, damage or speed

const MAX_HEALTH = 100
const MAX_ENERGY = 100
const MAX_SPEED = 500
const START_DAMAGE = 15
const START_SPEED = 150

var health: int = MAX_HEALTH:
	set(value):
		health = clampi(value, 0, MAX_HEALTH)
		stats_changed.emit()
var energy: int = MAX_ENERGY:
	set(value):
		energy = clampi(value, 0, MAX_ENERGY)
		stats_changed.emit()
var score: int = 0:
	set(value):
		score = value
		stats_changed.emit()
#damage and speed are higher than their base while a powerup is active
var damage: int = START_DAMAGE:
	set(value):
		damage = value
		stats_changed.emit()
var speed: int = START_SPEED:
	set(value):
		speed = mini(value, MAX_SPEED)
		stats_changed.emit()
var base_damage: int = START_DAMAGE #goes up with the difficulty
var base_speed: int = START_SPEED
var rate: int = 1 #energy rate
var high_score: int = 0
var save_path: String = "user://highscore.cfg"
#In touch mode a tap anywhere would also count as a mouse click, so only the touch button attacks
var touch_mode: bool = false:
	set(value):
		touch_mode = value
		set_mouse_attack(not value)

func _ready() -> void:
	load_high_score()
	for platform in ["web_ios", "web_android", "android", "ios"]:
		if OS.has_feature(platform):
			touch_mode = true

func damage_boosted() -> bool:
	return damage > base_damage

func speed_boosted() -> bool:
	return speed > base_speed

func reset() -> void:
	base_speed = START_SPEED
	base_damage = START_DAMAGE
	health = MAX_HEALTH
	energy = MAX_ENERGY
	damage = base_damage
	speed = base_speed
	score = 0
	rate = 1

func set_mouse_attack(enabled: bool) -> void:
	for event in InputMap.action_get_events("attack"):
		if event is InputEventMouseButton:
			InputMap.action_erase_event("attack", event)
	if enabled:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.device = -1 #any mouse
		click.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", click)

func load_high_score() -> void:
	var save: ConfigFile = ConfigFile.new()
	if save.load(save_path) == OK:
		high_score = int(save.get_value("endless", "high_score", 0))

#call when a run ends. Returns true if the run set a new high score
func submit_score() -> bool:
	if score <= high_score:
		return false
	high_score = score
	var save: ConfigFile = ConfigFile.new()
	save.set_value("endless", "high_score", high_score)
	var err: Error = save.save(save_path)
	if err != OK:
		push_warning("Could not save the high score: " + error_string(err))
	return true

func music() -> AudioStreamPlayer:
	return $AudioStreamPlayer

func restart_music() -> void:
	music().pitch_scale = 1
	music().play()

func _on_audio_stream_player_finished() -> void:
	music().play()
