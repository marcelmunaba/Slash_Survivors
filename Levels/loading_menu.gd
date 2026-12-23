extends Control
const TIPS = ["Tip : Attacks cost energy. Time them well.", 
			"Tip : Kills give energy.",
			"Tip : Powerups stack.",
			"Tip : Commanders hit hard, but slowly.",
			"Tip : The damage powerup also gives you reach."]
const DESKTOP_TIPS = ["Tip : Left click attacks while you move.",
			"Tip : Hold Shift to sprint. It costs energy.",
			"Tip : Surrounded? Press Q, then click to cleave."]
const MOBILE_TIPS = ["Tip : Tap X with your other thumb while you move.",
			"Tip : Hold >> to sprint. It costs energy.",
			"Tip : Surrounded? Use the cleave."]
const LEVEL = "res://Levels/level.tscn"
#scenes that the level's scripts preload, so they aren't listed as parts of the level itself
const PRELOADED = ["res://Enemy/enemy1.tscn", "res://Enemy/mini_boss.tscn", "res://Enemy/archer.tscn", "res://Enemy/arrow.tscn",
			"res://Levels/powerups.tscn", "res://Levels/game_over.tscn", "res://joystick/virtual_joystick.tscn", "res://joystick/attack_joystick.tscn"]
const FRAME_BUDGET = 10 #ms of loading per frame, so that the background keeps moving
var files: Array[String] = [] #everything the level needs, the level itself last
var loaded: Array[Resource] = [] #keeps the files in memory until the level starts
var done: bool = false

func _ready() -> void:
	$bg.play("default")
	$tip.text = (TIPS + (MOBILE_TIPS if Global.mobile else DESKTOP_TIPS)).pick_random()
	for path in PRELOADED:
		add_file(path)
	add_file(LEVEL)

#lists a file after the files it depends on
func add_file(path: String) -> void:
	if path in files:
		return
	for dependency in ResourceLoader.get_dependencies(path):
		#"uid::type::path" or only the path
		var parts: PackedStringArray = dependency.split("::")
		var file: String = parts[parts.size() - 1]
		if file != path and ResourceLoader.exists(file):
			add_file(file)
	files.append(path)

#The web build has no threads, so the level is loaded in small steps here. The bar shows how many files are done
func load_files() -> void:
	var start: int = Time.get_ticks_msec()
	while loaded.size() < files.size() and Time.get_ticks_msec() - start < FRAME_BUDGET:
		loaded.append(load(files[loaded.size()]))
	$ProgressBar.value = 100.0 * loaded.size() / files.size()

func _process(_delta: float) -> void:
	if loaded.size() < files.size():
		load_files()
		return
	if !done:
		Global.unpack_music(Global.RUN_MUSIC)
		$loading.text = "Tap to Start" if Global.mobile else "Space / Left Click to Start"
		$loading.add_theme_font_size_override("font_size", 40)
		$flashing_timer.start()
		done = true
		return
	#just_pressed also catches clicks shorter than one frame
	if Input.is_action_just_pressed("attack") or Input.is_action_just_pressed("mouse left click"):
		Global.opening = true
		get_tree().change_scene_to_packed(loaded[-1])

func _on_flashing_timer_timeout() -> void:
	$loading.visible = not $loading.visible
