extends Node
#The state of the current run, the high score and the music. Kept while the scenes change

signal stats_changed #health, energy, score, damage or speed
signal healed(before: int) #by a powerup

#both repeat by themselves, without a gap
const MENU_MUSIC = preload("res://assets/Audio/last_light.ogg")
const RUN_MUSIC = preload("res://assets/Audio/dusk_run.ogg")
const FADE_TIME = 2.5 #seconds until the menu music is at full volume
const MAX_HEALTH = 100 #at the start
const MAX_ENERGY = 100
const MAX_SPEED = 500
const START_DAMAGE = 15
const START_SPEED = 150

var max_health: int = MAX_HEALTH #goes up with an upgrade
var health: int = MAX_HEALTH:
	set(value):
		health = clampi(value, 0, max_health)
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
var upgrades: Dictionary = {} #chosen at a level up: how often, see upgrades.gd
var high_score: int = 0
var first_run: bool = true #nobody played here yet, so the information page comes before the run
var before_run: bool = false #the information page was opened on the way to a run, not from the menu
var save_path: String = "user://highscore.cfg"
var intro_played: bool = false #the menu zooms out from the sword only when the game starts
var opening: bool = false #the next run starts with the scene at the house, not after a retry
var fade: Tween #of the menu music
var mobile: bool = false #on a phone or tablet, as an app or in the browser
#In touch mode a tap anywhere would also count as a mouse click, so only the touch button attacks
var touch_mode: bool = false:
	set(value):
		touch_mode = value
		set_mouse_attack(not value)

#not in _ready, the first scene is added before that
func _enter_tree() -> void:
	mobile = is_mobile()
	get_tree().node_added.connect(show_for_platform)

func _ready() -> void:
	load_high_score()
	unpack_music(MENU_MUSIC)
	if mobile:
		touch_mode = true

func is_mobile() -> bool:
	for platform in ["web_ios", "web_android", "android", "ios"]:
		if OS.has_feature(platform):
			return true
	#the browser on an iPad says it is a Mac, but Macs have no touch screen
	return OS.has_feature("web") and JavaScriptBridge.eval("navigator.userAgent.includes('Macintosh') && navigator.maxTouchPoints > 1", true)

#The quit and fullscreen buttons, keyboard controls and joystick switch are in the group "desktop_only", the touch controls in "mobile_only"
func show_for_platform(node: Node) -> void:
	if node.is_in_group("desktop_only" if mobile else "mobile_only"):
		node.hide()

func damage_boosted() -> bool:
	return damage > base_damage

func energy_boosted() -> bool:
	return rate > 1

func speed_boosted() -> bool:
	return speed > base_speed

func reset() -> void:
	base_speed = START_SPEED
	base_damage = START_DAMAGE
	max_health = MAX_HEALTH
	health = max_health
	energy = MAX_ENERGY
	damage = base_damage
	speed = base_speed
	score = 0
	rate = 1
	upgrades.clear()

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
		first_run = high_score == 0 and not save.get_value("info", "seen", false)

#call when a run ends. Returns true if the run set a new high score
func submit_score() -> bool:
	if score <= high_score:
		return false
	high_score = score
	save()
	return true

func save() -> void:
	var file: ConfigFile = ConfigFile.new()
	file.set_value("endless", "high_score", high_score)
	file.set_value("info", "seen", not first_run)
	var err: Error = file.save(save_path)
	if err != OK:
		push_warning("Could not save the high score: " + error_string(err))

func music() -> AudioStreamPlayer:
	return $AudioStreamPlayer

#stops the game but not the music, unlike the pause menu
func freeze(on: bool) -> void:
	#in this order the music is never paused, not even for a moment. In the browser it would start again
	if on:
		music().process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = on
	if not on:
		music().process_mode = PROCESS_MODE_INHERIT

func restart_music() -> void:
	music().pitch_scale = 1
	music().play()

func _on_audio_stream_player_finished() -> void:
	music().play()

#browsers unpack a whole song when it is first played, which can make the game stutter. This does it earlier
func unpack_music(song: AudioStream) -> void:
	if OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(song):
		AudioServer.register_stream_as_sample(song)

func play_music(song: AudioStream) -> void:
	if fade:
		fade.kill()
	music().stream = song
	set_music_volume(1)
	if song == MENU_MUSIC: #starts softly, the music of the run at once
		set_music_volume(0)
		fade = create_tween()
		fade.tween_method(set_music_volume, 0.0, 1.0, FADE_TIME)
	restart_music()

func set_music_volume(amount: float) -> void:
	music().volume_db = linear_to_db(maxf(amount, 0.001))
