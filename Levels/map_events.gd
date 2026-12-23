class_name MapEvents
extends Node
#A short event about once a minute: an ambush, a rain of arrows or a supply drop.
#Each one is announced first and then runs for a few seconds

signal announced(text: String)

enum Kind {AMBUSH, ARROWS, SUPPLIES}
const CRATE = preload("res://Levels/supply_crate.tscn")
const FIRST_PAUSE = 35.0 #seconds before the first warning
const PAUSE = 42.0 #seconds between two events
const WARNING = 3.0
const TIMES = [12.0, 12.0, 20.0] #seconds, by kind
#an ambush: a line of elites from one side. More soldiers in every tier
const AMBUSH_SOLDIERS = 3
const AMBUSH_ARCHERS = 2
const SIDES = {
	"left": [Vector2(-24, 290), Vector2(-24, 350), Vector2(-24, 410), Vector2(-24, 470), Vector2(-24, 530), Vector2(-24, 590)],
	"right": [Vector2(1262, 550), Vector2(1262, 610), Vector2(1262, 670), Vector2(1262, 730), Vector2(1262, 790), Vector2(1262, 850)],
	"south": [Vector2(330, 940), Vector2(400, 940), Vector2(470, 940), Vector2(540, 940), Vector2(610, 940), Vector2(680, 940)],
}
#the rain of arrows: a volley every VOLLEY_TIME, always one arrow where the player stands
const VOLLEY_TIME = 1.8
const VOLLEY_SIZE = 6
const VOLLEY_RANGE = 300.0 #pixels around the player
const ARROW_DAMAGE = 8
const FIELD = Rect2(0, -70, 1250, 990)
const HOUSE = Rect2(360, -150, 480, 350)
#open places for the supplies
const DROPS = [Vector2(130, 330), Vector2(150, 760), Vector2(420, 640), Vector2(720, 780), Vector2(960, 330), Vector2(1000, 520), Vector2(1060, 60)]
const DROP_DISTANCE = 260.0 #from the player, at least

enum Phase {PAUSE, WARNING, RUNNING}
var phase: Phase = Phase.PAUSE
var time: float = FIRST_PAUSE #left in this phase
var kind: Kind
var next_kinds: Array = [] #so that every kind comes before one comes again
var side: String
var soldiers_to_come: int = 0 #of the ambush
var archers_to_come: int = 0
var volley_time: float = 0.0
var crate: SupplyCrate
@onready var level: Node = get_parent()
@onready var player: Player = $"../ysort/Player"
@onready var spawner: Node = $"../spawner"
@onready var ground: Node2D = $"../map_changes" #things here are drawn under the characters
@onready var pointer: EdgePointer = $"../CanvasLayer/pointer"

func _process(delta: float) -> void:
	time -= delta
	if phase == Phase.RUNNING:
		run(delta)
	if time > 0:
		return
	match phase:
		Phase.PAUSE: warn(pick_kind())
		Phase.WARNING: start()
		Phase.RUNNING: finish()

#the player died
func stop() -> void:
	finish()
	set_process(false)
	$arrow_rain.stop()
	for mark in get_tree().get_nodes_in_group("arrow_marks"):
		mark.queue_free()

func pick_kind() -> Kind:
	if next_kinds.is_empty():
		next_kinds = Kind.values()
		next_kinds.shuffle()
		if next_kinds[0] == kind:
			next_kinds.reverse()
	#nobody left to guard the supplies: they come later
	if next_kinds[0] == Kind.SUPPLIES and spawner.is_full("bosses"):
		if next_kinds.size() == 1:
			next_kinds.append([Kind.AMBUSH, Kind.ARROWS].pick_random())
		return next_kinds.pop_at(1)
	return next_kinds.pop_front()

func warn(new_kind: Kind) -> void:
	kind = new_kind
	phase = Phase.WARNING
	time = WARNING
	match kind:
		Kind.AMBUSH:
			side = SIDES.keys().pick_random()
			#the usual soldiers wait, so that there is room for these
			spawner.hold_soldiers(true)
			pointer.point_at(SIDES[side][2].lerp(SIDES[side][3], 0.5))
			announced.emit("Ambush!") #the arrow shows from where
		Kind.ARROWS:
			announced.emit("Arrow rain!")
		Kind.SUPPLIES:
			announced.emit("Supply drop!")

func start() -> void:
	phase = Phase.RUNNING
	time = TIMES[kind]
	match kind:
		Kind.AMBUSH:
			pointer.clear()
			soldiers_to_come = AMBUSH_SOLDIERS + maxi(spawner.tier_index, 0)
			archers_to_come = AMBUSH_ARCHERS
		Kind.ARROWS:
			volley_time = 0.0
		Kind.SUPPLIES:
			drop_supplies()

func run(delta: float) -> void:
	match kind:
		Kind.AMBUSH:
			send_ambush()
		Kind.ARROWS:
			volley_time -= delta
			if volley_time <= 0 and time > ArrowMark.WARNING:
				volley_time += VOLLEY_TIME
				shoot_volley()
		Kind.SUPPLIES:
			if not is_instance_valid(crate):
				time = 0

func finish() -> void:
	phase = Phase.PAUSE
	time = PAUSE
	soldiers_to_come = 0
	archers_to_come = 0
	spawner.hold_soldiers(false)
	pointer.clear()
	if is_instance_valid(crate):
		crate.queue_free()

#as many as there is room for, the others follow
#the archers at the ends of the line, the soldiers between them
func send_ambush() -> void:
	var places: Array = SIDES[side]
	while archers_to_come > 0 and not spawner.is_full("archers"):
		archers_to_come -= 1
		spawner.add_archer(places[0 if archers_to_come == 0 else -1]).become_elite()
	while soldiers_to_come > 0 and not spawner.is_full("soldiers"):
		soldiers_to_come -= 1
		var between: int = places.size() - 2
		#every further line behind the one before
		var back: Vector2 = Vector2(30, 0) if side == "south" else Vector2(0, 30)
		var place: Vector2 = places[1 + soldiers_to_come % between]
		spawner.add_soldier(place + back * floori(soldiers_to_come / float(between))).become_elite()

#one sound for all: far bows, then the arrows come down when the marks are full
func shoot_volley() -> void:
	$arrow_rain.play()
	add_mark(player.position + ArrowMark.FEET)
	for i in VOLLEY_SIZE - 1 + maxi(spawner.tier_index, 0):
		var place: Vector2 = player.position + Vector2.from_angle(randf() * TAU) * randf_range(80, VOLLEY_RANGE)
		if FIELD.has_point(place) and not HOUSE.has_point(place):
			add_mark(place)

func add_mark(place: Vector2) -> void:
	var mark: ArrowMark = ArrowMark.new()
	mark.position = place
	mark.player = player
	mark.damage = ARROW_DAMAGE
	ground.add_child(mark)

func drop_supplies() -> void:
	var places: Array = DROPS.filter(func(at: Vector2) -> bool: return at.distance_to(player.position) > DROP_DISTANCE)
	var place: Vector2 = places.pick_random()
	crate = CRATE.instantiate()
	crate.position = place
	crate.lifetime = TIMES[Kind.SUPPLIES]
	crate.opened.connect(spawner.spawn_supplies.bind(place))
	level.get_node("ysort").add_child(crate)
	pointer.point_at(place)
	if not spawner.is_full("bosses"):
		spawner.add_boss(place + Vector2(75, 30)).guarding = true #next to it, so that both can be seen
