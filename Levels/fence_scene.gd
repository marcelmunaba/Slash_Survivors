class_name FenceScene
extends MapScene
#Shows how the fence breaks and soldiers march in

const WAIT = 0.35 #before it breaks
const LOOK = 0.4 #before the soldiers come, and after they are in
const SOLDIERS = [Vector2(1045, -50), Vector2(1099, -50), Vector2(1045, -100), Vector2(1099, -100)] #where they stop
const MARCH = 170.0 #pixels, from above the edge of the map
const MARCH_TIME = 2.0
const PLAYER_ROOM = Vector2(90, 75) #they stop before him if he stands in the way

var marching: Array[Enemy] = []
@onready var changes: MapChanges = $"../map_changes"

func play() -> void:
	changes.process_mode = PROCESS_MODE_ALWAYS #for the bits of wood, the sound and the light
	var tween: Tween = go_to(MapChanges.GAP.get_center())
	tween.tween_interval(WAIT)
	tween.tween_callback(changes.break_fence)
	shake(tween, 6)
	tween.tween_interval(LOOK)
	tween.tween_callback(march)
	tween.tween_interval(MARCH_TIME + LOOK)
	go_back(tween)

#moved from here, because the enemies stand still while the game is frozen. Afterwards they fight like all others
func march() -> void:
	var player: Player = view.get_parent()
	var back: float = 0.0
	if absf(player.position.x - MapChanges.GAP.get_center().x) < PLAYER_ROOM.x:
		back = maxf(SOLDIERS[0].y + PLAYER_ROOM.y - player.position.y, 0)
	for place: Vector2 in SOLDIERS:
		var soldier: Enemy = $"../spawner".add_soldier(place - Vector2(0, MARCH + back))
		soldier.sprite.process_mode = PROCESS_MODE_ALWAYS
		soldier.sprite.play("walk_front")
		marching.append(soldier)
		create_tween().tween_property(soldier, "position:y", place.y - back, MARCH_TIME)

func end() -> void:
	changes.process_mode = PROCESS_MODE_INHERIT
	for soldier in marching:
		soldier.sprite.process_mode = PROCESS_MODE_INHERIT
	marching.clear()
	super()
