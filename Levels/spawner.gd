extends Node
#Spawns the enemies and powerups. The higher the score, the more and the stronger the enemies

signal announced(text: String, color: Color)

const SOLDIER = preload("res://Enemy/enemy1.tscn")
const ARCHER = preload("res://Enemy/archer.tscn")
const MINI_BOSS = preload("res://Enemy/mini_boss.tscn")
const POWERUP = preload("res://Levels/powerups.tscn")
#most enemies alive at the same time
const MAX_ARCHERS = 4 #so arrows stay dodgeable
const MAX_SOLDIERS = 18
const MAX_BOSSES = 3
#each timer always spawns at the same marker
const SOLDIER_TIMERS = {
	"enemy_spawn_1": "Marker2D", "enemy_spawn_2": "Marker2D2", "enemy_spawn_3": "Marker2D3",
	"enemy_spawn_4": "Marker2D4", "enemy_spawn_5": "Marker2D5", "enemy_spawn_6": "Marker2D6",
}
const BOSS_TIMERS = {
	"mini_boss_spawn": "Marker2D2", "mini_boss_spawn2": "Marker2D4", "mini_boss_spawn3": "Marker2D6",
}
#Each tier starts at its score. soldiers, bosses and archers are the seconds between two spawns
#per timer, 0 = not used yet. From the third tier on soldiers survive one normal hit,
#but not one with DAMAGE UP (+20)
const TIERS = [
	{"score": 0, "text": "", "color": Color.WHITE,
		"damage": 15, "soldier_health": 15, "boss_health": 150, "boss_damage": 15,
		"soldiers": [12, 12, 12, 0, 0, 0], "bosses": [60, 0, 0], "archers": 12},
	{"score": 200, "text": "DIFFICULTY+", "color": Color(1, 0.8, 0.38),
		"damage": 15, "soldier_health": 15, "boss_health": 180, "boss_damage": 15,
		"soldiers": [10, 10, 12, 0, 0, 0], "bosses": [50, 0, 0], "archers": 10},
	{"score": 450, "text": "DIFFICULTY++\nBASE DAMAGE+", "color": Color(0.98, 0.62, 0.25),
		"damage": 20, "soldier_health": 35, "boss_health": 220, "boss_damage": 17,
		"soldiers": [9, 9, 9, 14, 0, 0], "bosses": [45, 0, 0], "archers": 9},
	{"score": 800, "text": "DIFFICULTY+++\nBASE DAMAGE++", "color": Color(0.93, 0.4, 0.27),
		"damage": 30, "soldier_health": 45, "boss_health": 270, "boss_damage": 20,
		"soldiers": [8, 8, 8, 12, 14, 0], "bosses": [30, 70, 0], "archers": 8},
	{"score": 1300, "text": "DIFFICULTY++++\nBASE DAMAGE+++", "color": Color(0.97, 0.3, 0.3),
		"damage": 40, "soldier_health": 60, "boss_health": 330, "boss_damage": 23,
		"soldiers": [7, 7, 7, 9, 10, 14], "bosses": [30, 45, 70], "archers": 6},
]
const ENDLESS_STEP = 400 #points per endless level, after the last tier
const ENDLESS_SPAWN = 0.94 #times the spawn time, per endless level
#shortest seconds between two spawns of one timer
const MIN_SOLDIER_TIME = 3.0
const MIN_BOSS_TIME = 18.0
const MIN_ARCHER_TIME = 4.0

@export var world: Node2D #the enemies and powerups are added here
var tier_index: int = -1 #current entry of TIERS
var endless_level: int = 0
#for the enemies that spawn next
var soldier_health: int = 15
var boss_health: int = 150
var boss_damage: int = 15

func _ready() -> void:
	for timer: String in SOLDIER_TIMERS:
		get_node(timer).timeout.connect(spawn_soldier.bind(SOLDIER_TIMERS[timer]))
	for timer: String in BOSS_TIMERS:
		get_node(timer).timeout.connect(spawn_boss.bind(BOSS_TIMERS[timer]))
	$archer_spawn.timeout.connect(spawn_archer)
	$powerup_timer.timeout.connect(spawn_powerup)

func _process(_delta: float) -> void:
	update_difficulty()

#no new enemies from here on
func stop() -> void:
	set_process(false)
	for timer: String in SOLDIER_TIMERS.keys() + BOSS_TIMERS.keys() + ["archer_spawn"]:
		get_node(timer).stop()

func spawn_soldier(marker: String) -> void:
	if get_tree().get_nodes_in_group("soldiers").size() >= MAX_SOLDIERS:
		return
	var soldier: Enemy = SOLDIER.instantiate()
	soldier.health = soldier_health
	#enemies that need more than one hit give back more of the energy
	soldier.kill_energy = 6 if soldier_health > Global.base_damage else 2
	soldier.add_to_group("soldiers")
	spawn(soldier, $StartPositions.get_node(marker))

func spawn_boss(marker: String) -> void:
	if get_tree().get_nodes_in_group("bosses").size() >= MAX_BOSSES:
		return
	var boss: Enemy = MINI_BOSS.instantiate()
	boss.health = boss_health
	boss.damage = boss_damage
	boss.add_to_group("bosses")
	spawn(boss, $StartPositions.get_node(marker))

func spawn_archer() -> void:
	if get_tree().get_nodes_in_group("archers").size() < MAX_ARCHERS:
		spawn(ARCHER.instantiate(), $StartPositions.get_children().pick_random())

func spawn_powerup() -> void:
	var powerup: Node2D = POWERUP.instantiate()
	powerup.position = $powerup_locations.get_child(randi_range(0, 2)).position
	world.add_child(powerup)

func spawn(enemy: Enemy, marker: Node2D) -> void:
	enemy.position = marker.position
	enemy.y_sort_enabled = true
	world.add_child(enemy)

#moves on to the next tier, or the next endless level, once the score is high enough
func update_difficulty() -> void:
	while tier_index + 1 < TIERS.size() and Global.score >= TIERS[tier_index + 1].score:
		tier_index += 1
		apply_tier(TIERS[tier_index])
	if tier_index == TIERS.size() - 1:
		var level: int = (Global.score - TIERS[-1].score) / ENDLESS_STEP
		if level > endless_level:
			endless_level = level
			apply_endless()

func apply_tier(tier: Dictionary) -> void:
	soldier_health = tier.soldier_health
	boss_health = tier.boss_health
	boss_damage = tier.boss_damage
	#keep the bonus of a running DAMAGE UP
	var bonus: int = Global.damage - Global.base_damage
	Global.base_damage = tier.damage
	Global.damage = tier.damage + bonus
	set_spawn_times(tier, 1.0)
	if tier.text != "":
		announced.emit(tier.text, tier.color)

#from here on the last tier gets harder with every level. The base damage stays the same
func apply_endless() -> void:
	var tier: Dictionary = TIERS[-1]
	soldier_health = tier.soldier_health + 5 * endless_level
	boss_health = tier.boss_health + 30 * endless_level
	boss_damage = tier.boss_damage + endless_level
	set_spawn_times(tier, pow(ENDLESS_SPAWN, endless_level))
	announced.emit("ENDLESS LEVEL " + str(endless_level), tier.color)

#a running timer keeps its countdown and uses the new time from the next spawn on
func set_spawn_times(tier: Dictionary, factor: float) -> void:
	for i in SOLDIER_TIMERS.size():
		set_spawn_time(SOLDIER_TIMERS.keys()[i], tier.soldiers[i], factor, MIN_SOLDIER_TIME)
	for i in BOSS_TIMERS.size():
		set_spawn_time(BOSS_TIMERS.keys()[i], tier.bosses[i], factor, MIN_BOSS_TIME)
	set_spawn_time("archer_spawn", tier.archers, factor, MIN_ARCHER_TIME)

func set_spawn_time(timer_name: String, seconds: float, factor: float, shortest: float) -> void:
	if seconds == 0: #not used in this tier
		return
	var timer: Timer = get_node(timer_name)
	timer.wait_time = maxf(seconds * factor, shortest)
	if timer.is_stopped():
		timer.start()
