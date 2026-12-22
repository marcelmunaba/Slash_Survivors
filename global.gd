extends Node

var health = 100
const MAX_HEALTH = 100
var energy = 100
const MAX_ENERGY = 100
var rate = 1 #energy rate
var damage = 15
var STARTING_DMG = 15
var speed = 150
var STARTING_SPD = 150
var MAX_SPEED = 500
var no_energy = false
var on_powerup = false
var score = 0
var touch_mode = false
var cleave_cooldown = 0.0 #seconds until the cleave can be used again
var cleave_cost = 30 #set by Player/cleave.gd
var cleave_denied = 0.0 #seconds left to show that the cleave could not be used
var cleave_aim = Vector2.ZERO #direction from the touch pad, zero when it isn't used
var cleave_held = false #a finger is on the touch pad
var high_score = 0
const SAVE_PATH = "user://highscore.cfg"

func _ready():
	load_high_score()
	if OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("android") or OS.has_feature("ios"):
		touch_mode = true
		for x in InputMap.action_get_events("attack"):
			if x is InputEventMouseButton: 
				InputMap.action_erase_event("attack", x)
		
func load_high_score():
	var save = ConfigFile.new()
	if save.load(SAVE_PATH) == OK:
		high_score = int(save.get_value("endless", "high_score", 0))

#call when a run ends. Returns true if the run set a new high score
func submit_score():
	if score <= high_score:
		return false
	high_score = score
	var save = ConfigFile.new()
	save.set_value("endless", "high_score", high_score)
	var err = save.save(SAVE_PATH)
	if err != OK:
		push_warning("Could not save the high score: " + error_string(err))
	return true

func getAudio():
	return $AudioStreamPlayer
	
func reset():
	STARTING_SPD = 150
	STARTING_DMG = 15
	health = MAX_HEALTH
	energy = MAX_ENERGY
	damage = STARTING_DMG
	speed = STARTING_SPD
	score = 0
	no_energy = false
	on_powerup = false
	rate = 1
	
func _process(_delta):
	energy_check()
	if damage > STARTING_DMG or speed > STARTING_SPD:
		Global.on_powerup = true
	else:
		Global.on_powerup = false

func energy_check():
	if energy < 5:
		no_energy = true
	else:
		no_energy = false
		
func energy_suff():
	return energy >= 5

func powerupid():
	if damage > STARTING_DMG and speed > STARTING_SPD:
		return 99
	elif damage > STARTING_DMG:
		return 0
	elif speed > STARTING_SPD:
		return 3
	
func restartMusic():
	$AudioStreamPlayer.pitch_scale = 1
	$AudioStreamPlayer.play(0)

func _on_audio_stream_player_finished():
	$AudioStreamPlayer.play(0) # Replace with function body.

