class_name HeroSnippet
extends Node2D
#The real hero, showing one of his moves over and over on the information page

const PLAYER = preload("res://Player/Player.tscn")
const PAUSE = {"attack": 0.6, "cleave": 1.6} #seconds between two times

var move: String = "attack" #attack, sprint or cleave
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
	hero.get_node("energy_timer").stop()
	for sound: AudioStreamPlayer in cleave.find_children("*", "AudioStreamPlayer"):
		sound.stream = null
	for part: Node in [hero, cleave.get_node("effect"), cleave.aura, player.get_node("dust_layer/dust")]:
		part.process_mode = PROCESS_MODE_ALWAYS
	player.get_node("no_energy_icon").hide()
	player.get_node("powerup_icon").hide()
	hero.face(Vector2.RIGHT)
	hero.move(Vector2.ZERO)

func _process(delta: float) -> void:
	match move:
		"sprint":
			hero.move(Vector2.RIGHT * Global.START_SPEED * Player.SPRINT_BOOST, true)
		"attack":
			if not play_swing(delta) and waited(delta):
				hero.start_swing()
		"cleave":
			play_cleave(delta)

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
