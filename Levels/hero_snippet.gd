class_name HeroSnippet
extends Node2D
#The real hero, showing one of his moves over and over on the information page

const PLAYER = preload("res://Player/Player.tscn")
const PAUSE = {"attack": 0.6, "cleave": 1.6, "dash": 1.0, "shockwave": 1.4} #seconds between two times
const DASH_SHARE = 0.5 #of the real distance, to stay in the picture

var move: String = "attack" #attack, sprint, cleave, dash or shockwave
var wait: float = 0.3
var player: Player
var hero: Hero
var cleave: Cleave

func _ready() -> void:
	player = PLAYER.instantiate()
	player.position = Vector2.ZERO
	player.process_mode = PROCESS_MODE_DISABLED #no controls and no energy use, only what is played here
	add_child(player)
	hero = player.hero
	cleave = player.cleave
	player.dash.get_node("whoosh").stream = null
	for sound: String in ["boom", "charge_sound"]:
		player.shockwave.get_node(sound).stream = null
	player.shockwave.top_level = false #or it would not be in the picture
	for sound: AudioStreamPlayer in cleave.find_children("*", "AudioStreamPlayer"):
		sound.stream = null
	for part: Node in [hero, cleave.get_node("effect"), cleave.aura, player.get_node("dust_layer/dust"),
			player.get_node("dust_layer/dash_wind"), player.dash.get_node("wind")]:
		part.process_mode = PROCESS_MODE_ALWAYS
	player.get_node("no_energy_icon").hide()
	player.get_node("powerup_icon").hide()
	hero.face(Vector2.RIGHT)
	hero.move(Vector2.ZERO)
	if move == "dash":
		player.position.x = -Dash.SPEED * Dash.TIME * DASH_SHARE / 2

func _process(delta: float) -> void:
	match move:
		"sprint":
			hero.move(Vector2.RIGHT * Global.START_SPEED * Player.SPRINT_BOOST, true)
		"attack":
			if not play_swing(delta) and waited(delta):
				hero.start_swing()
		"cleave":
			play_cleave(delta)
		"dash":
			play_dash(delta)
		"shockwave":
			play_shockwave(delta)

func waited(delta: float) -> bool:
	wait -= delta
	if wait > 0:
		return false
	wait = PAUSE[move]
	return true

func play_swing(delta: float) -> bool:
	if not hero.swinging():
		return false
	hero.update_swing(delta)
	if not hero.swinging():
		hero.move(Vector2.ZERO)
	return true

#the same steps as in cleave.gd, which needs energy and a click
func play_cleave(delta: float) -> void:
	if cleave.charging():
		cleave.charge += delta
		cleave.aura.show_charge(minf(cleave.charge / Cleave.WINDUP, 0.999))
		hero.show_stance(cleave.charge, false)
		if cleave.charge >= Cleave.WINDUP:
			cleave.slash()
		return
	cleave.time += delta
	cleave.visible = cleave.time < Cleave.DURATION
	if not play_swing(delta) and waited(delta):
		cleave.visible = true
		cleave.charge = 0.0

#from side to side in the picture. The same steps as in dash.gd
func play_dash(delta: float) -> void:
	var dash: Dash = player.dash
	dash.show_wind(delta)
	if dash.active():
		player.position += dash.velocity(delta) * delta * DASH_SHARE
		hero.move(dash.direction, true)
	elif waited(delta):
		var side: Vector2 = Vector2.RIGHT if player.position.x <= 0 else Vector2.LEFT
		hero.face(side)
		dash.start(side)
	else:
		hero.move(Vector2.ZERO)

#the same steps as in shockwave.gd
func play_shockwave(delta: float) -> void:
	var wave: Shockwave = player.shockwave
	wave.advance(delta)
	if wave.active():
		hero.show_thrust(wave.in_ground())
		return
	hero.move(Vector2.ZERO)
	if wave.time < 0 and waited(delta):
		wave.start()
