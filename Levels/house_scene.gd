class_name HouseScene
extends MapScene
#The first endless level: flaming arrows hit the house, and it burns for the rest of the run

const WAIT = 0.2 #before the first arrow
const LOOK = 1.3 #at the burning house

@onready var fire: HouseFire = $"../ysort/house/fire"
@onready var changes: MapChanges = $"../map_changes"

func play() -> void:
	playing = true #the choice of an upgrade waits for it, see level_up.gd
	if $"../fence_scene".playing:
		await $"../fence_scene".finished
	fire.process_mode = PROCESS_MODE_ALWAYS
	changes.process_mode = PROCESS_MODE_ALWAYS #for the light
	var tween: Tween = go_to($"../ysort/house".position)
	tween.tween_interval(WAIT)
	tween.tween_callback(fire.shoot)
	tween.tween_interval(HouseFire.LAST_HIT)
	shake(tween, 5)
	tween.tween_interval(LOOK)
	go_back(tween)

func end() -> void:
	fire.process_mode = PROCESS_MODE_INHERIT
	changes.process_mode = PROCESS_MODE_INHERIT
	super()
