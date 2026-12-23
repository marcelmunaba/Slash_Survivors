extends Node
#Spawns the enemies and powerups. The higher the score, the more and the stronger the enemies

signal announced(text: String, color: Color)
signal tier_started(index: int) #map_changes.gd changes the map
signal endless_started(level: int)

const SOLDIER = preload("res://Enemy/enemy1.tscn")
const ARCHER = preload("res://Enemy/archer.tscn")
const MINI_BOSS = preload("res://Enemy/mini_boss.tscn")
const POWERUP = preload("res://Levels/powerups.tscn")
const Powerup = preload("res://Levels/powerups.gd")
#most enemies alive at the same time
const MAX_ARCHERS = 4 #so arrows stay dodgeable
const MAX_SOLDIERS = 18
const MAX_BOSSES = 3
const LIMITS = {"archers": MAX_ARCHERS, "soldiers": MAX_SOLDIERS, "bosses": MAX_BOSSES} #by group
#each timer always spawns at the same marker. Marker2D7 is behind the fence, which breaks when enemy_spawn_5 starts
const SOLDIER_TIMERS = {
	"enemy_spawn_1": "Marker2D", "enemy_spawn_2": "Marker2D2", "enemy_spawn_3": "Marker2D3",
	"enemy_spawn_4": "Marker2D4", "enemy_spawn_5": "Marker2D7", "enemy_spawn_6": "Marker2D5",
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
		"soldiers": [10, 10, 10, 0, 0, 0], "bosses": [55, 0, 0], "archers": 10},
	{"score": 150, "text": "DIFFICULTY+", "color": Color(1, 0.8, 0.38),
		"damage": 15, "soldier_health": 15, "boss_health": 180, "boss_damage": 15,
		"soldiers": [8, 8, 10, 0, 0, 0], "bosses": [45, 0, 0], "archers": 9},
	{"score": 375, "text": "DIFFICULTY++\nBASE DAMAGE+", "color": Color(0.98, 0.62, 0.25),
		"damage": 20, "soldier_health": 35, "boss_health": 220, "boss_damage": 17,
		"soldiers": [7, 7, 8, 12, 0, 0], "bosses": [40, 0, 0], "archers": 8},
	{"score": 675, "text": "DIFFICULTY+++\nBASE DAMAGE++", "color": Color(0.93, 0.4, 0.27),
		"damage": 30, "soldier_health": 45, "boss_health": 270, "boss_damage": 20,
		"soldiers": [7, 7, 7, 10, 10, 0], "bosses": [30, 60, 0], "archers": 7},
	{"score": 1100, "text": "DIFFICULTY++++\nBASE DAMAGE+++", "color": Color(0.97, 0.3, 0.3),
		"damage": 40, "soldier_health": 60, "boss_health": 330, "boss_damage": 23,
		"soldiers": [6, 6, 6, 8, 8, 11], "bosses": [28, 42, 60], "archers": 5},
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

#while true no soldiers come from the timers. They go on where they stopped
func hold_soldiers(hold: bool) -> void:
	for timer: String in SOLDIER_TIMERS:
		get_node(timer).paused = hold

func is_full(group: String) -> bool:
	return get_tree().get_nodes_in_group(group).size() >= LIMITS[group]

func spawn_soldier(marker: String) -> void:
	if not is_full("soldiers"):
		add_soldier($StartPositions.get_node(marker).position)

func add_soldier(place: Vector2) -> Enemy:
	var soldier: Enemy = SOLDIER.instantiate()
	soldier.health = soldier_health
	#enemies that need more than one hit give back more of the energy
	soldier.kill_energy = 6 if soldier_health > Global.base_damage else 2
	soldier.add_to_group("soldiers")
	spawn(soldier, place)
	return soldier

func spawn_boss(marker: String) -> void:
	if not is_full("bosses"):
		add_boss($StartPositions.get_node(marker).position)

func add_boss(place: Vector2) -> Enemy:
	var boss: Enemy = MINI_BOSS.instantiate()
	boss.health = boss_health
	boss.damage = boss_damage
	boss.add_to_group("bosses")
	spawn(boss, place)
	return boss

func add_archer(place: Vector2) -> Enemy:
	var archer: Enemy = ARCHER.instantiate()
	spawn(archer, place)
	return archer

func spawn_archer() -> void:
	if not is_full("archers"):
		var markers: Array = $StartPositions.get_children().filter(func(marker: Node) -> bool: return marker.name != "Marker2D7")
		add_archer(markers.pick_random().position) #never behind the fence, nobody could reach him there

func spawn_powerup() -> void:
	add_powerup($powerup_locations.get_child(randi_range(0, 2)).position, randi_range(0, 3))

func add_powerup(place: Vector2, kind: int) -> void:
	var powerup: Node2D = POWERUP.instantiate()
	powerup.id = kind
	powerup.position = place
	world.add_child(powerup)

#what is in a supply crate: health and one more powerup
func spawn_supplies(place: Vector2) -> void:
	add_powerup(place - Vector2(45, 0), Powerup.Kind.HP)
	add_powerup(place + Vector2(45, 0), [Powerup.Kind.DAMAGE, Powerup.Kind.ENERGY, Powerup.Kind.SPEED].pick_random())

func spawn(enemy: Enemy, place: Vector2) -> void:
	enemy.position = place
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
	tier_started.emit(tier_index)

#from here on the last tier gets harder with every level. The base damage stays the same
func apply_endless() -> void:
	var tier: Dictionary = TIERS[-1]
	soldier_health = tier.soldier_health + 5 * endless_level
	boss_health = tier.boss_health + 30 * endless_level
	boss_damage = tier.boss_damage + endless_level
	set_spawn_times(tier, pow(ENDLESS_SPAWN, endless_level))
	announced.emit("ENDLESS LEVEL " + str(endless_level), tier.color)
	endless_started.emit(endless_level)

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
