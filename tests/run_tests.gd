extends Node
#Plays small pieces of the real level and checks the rules. Every method that starts with test_ is run in a
#fresh level. The README says how to run it
#Ends with exit code 1 if a check failed

const LEVEL = preload("res://Levels/level.tscn")
const SOLDIER = preload("res://Enemy/enemy1.tscn")
const ARCHER = preload("res://Enemy/archer.tscn")
const MINI_BOSS = preload("res://Enemy/mini_boss.tscn")
const POWERUP = preload("res://Levels/powerups.tscn")
const TEST_SAVE = "user://test_highscore.cfg"

var level: Node
var player: Player
var spawner: Node
var current: String
var checks: int = 0
var failures: int = 0

func _ready() -> void:
	AudioServer.set_bus_mute(0, true)
	Global.save_path = TEST_SAVE #never touch the real high score
	for method in get_method_list():
		if method.name.begins_with("test_"):
			current = method.name
			start_level()
			await call(current)
			await end_level()
	DirAccess.remove_absolute(TEST_SAVE)
	print("%d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)

func start_level() -> void:
	Global.reset()
	Global.high_score = 0
	level = LEVEL.instantiate()
	add_child(level)
	player = level.get_node("ysort/Player")
	spawner = level.get_node("spawner")
	for thing in level.get_node("ysort").get_children():
		if thing is Enemy:
			thing.free()

func end_level() -> void:
	for action in ["ui_left", "ui_right", "ui_up", "ui_down", "sprint", "attack", "cleave", "dash", "shockwave"]:
		Input.action_release(action)
	Engine.time_scale = 1
	Global.touch_mode = false
	get_tree().paused = false
	level.queue_free()
	await get_tree().process_frame

func check(value: Variant, expected: Variant, what: String) -> void:
	checks += 1
	if value != expected:
		failures += 1
		printerr("FAILED %s: %s is %s, expected %s" % [current, what, value, expected])

func check_near(value: float, expected: float, margin: float, what: String) -> void:
	checks += 1
	if absf(value - expected) > margin:
		failures += 1
		printerr("FAILED %s: %s is %s, expected about %s" % [current, what, value, expected])

func add_enemy(scene: PackedScene, offset: Vector2) -> Enemy:
	var enemy: Enemy = scene.instantiate()
	enemy.position = player.position + offset
	level.get_node("ysort").add_child(enemy)
	return enemy

func frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func press(action: String) -> void:
	await get_tree().process_frame
	Input.action_press(action)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(action)

#--- Global ---

func test_stats_stay_in_range() -> void:
	Global.energy = 150
	check(Global.energy, 100, "energy")
	Global.health = -5
	check(Global.health, 0, "health")
	Global.speed = 900
	check(Global.speed, Global.MAX_SPEED, "speed")
	Global.health = 100

func test_high_score_is_saved() -> void:
	Global.score = 120
	check(Global.submit_score(), true, "new high score")
	check(Global.submit_score(), false, "same score again")
	Global.high_score = 0
	Global.load_high_score()
	check(Global.high_score, 120, "loaded high score")

func test_touch_mode_turns_the_mouse_attack_off() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	Global.touch_mode = true
	check(InputMap.action_has_event("attack", click), false, "mouse attack in touch mode")
	Global.touch_mode = false
	check(InputMap.action_has_event("attack", click), true, "mouse attack after touch mode")

func test_hud_shows_the_stats() -> void:
	Global.score = 45
	Global.health = 60
	Global.damage += 20
	var hud: CanvasLayer = level.get_node("CanvasLayer")
	check(hud.get_node("score_texture/score").text, ": 45", "score")
	check(hud.get_node("health_bar").value, 60.0, "health bar")

#--- Enemies ---

func test_enemies_walk_at_their_speed() -> void:
	for scene: PackedScene in [SOLDIER, MINI_BOSS]:
		var enemy: Enemy = add_enemy(scene, Vector2(0, 400)) #nothing in the way
		await frames(1)
		var start: Vector2 = enemy.position
		await frames(60)
		check_near(start.distance_to(enemy.position), enemy.speed, 2, "distance in one second")
		enemy.speed *= 2
		start = enemy.position
		await frames(60)
		check_near(start.distance_to(enemy.position), enemy.speed, 3, "distance at double speed")
		enemy.free()

func test_enemies_walk_around_obstacles() -> void:
	var places: Dictionary = { #where the enemy starts, where the player stands
		"house": [Vector2(400, 60), Vector2(860, -50)],
		"tree": [Vector2(1146, 480), Vector2(1146, 660)],
		"lamp": [Vector2(891, 110), Vector2(891, 280)],
		"flag": [Vector2(431, 380), Vector2(431, 540)],
		"invisible wall": [Vector2(100, 290), Vector2(100, 110)]}
	for place: String in places:
		player.position = places[place][1]
		var enemies: Array[Enemy] = []
		for scene: PackedScene in [SOLDIER, ARCHER, MINI_BOSS]:
			var enemy: Enemy = add_enemy(scene, places[place][0] - player.position)
			enemy.collision_mask = 33 #only the player and the obstacles, not each other
			enemy.speed = 240 #saves time
			enemy.damage = 0
			enemies.append(enemy)
		enemies[1].get_node("attacking_range").scale *= 0.3 #or he shoots from where he starts
		await frames(400) #the slowest one needs about 300
		for enemy in enemies:
			check(enemy.in_reach, true, "%s reached the player around the %s" % [enemy.name, place])
			enemy.free()

func test_enemies_do_not_stick_to_the_player() -> void:
	player.position = Vector2(620, 560)
	for scene: PackedScene in [SOLDIER, ARCHER, MINI_BOSS]:
		var enemy: Enemy = add_enemy(scene, Vector2(0, -60)) #standing on top of him
		enemy.speed = 0
		enemy.damage = 0
		for i in 40:
			enemy.position = enemy.position.move_toward(player.position, 1)
			await frames(1)
		var start: Vector2 = enemy.position
		Input.action_press("ui_right")
		await frames(30)
		Input.action_release("ui_right")
		check_near(enemy.position.x, start.x, 5, "place of the enemy after the player walked off")
		enemy.free()

func test_soldier_dies_and_gives_points() -> void:
	var soldier: Enemy = add_enemy(SOLDIER, Vector2(-300, 100))
	soldier.health = 35
	soldier.take_damage(20)
	check(soldier.dead, false, "dead after the first hit")
	Global.energy = 50
	soldier.take_damage(20)
	soldier.take_damage(20) #a dead enemy can't die again
	check(soldier.dead, true, "dead after the second hit")
	await frames(60)
	check(is_instance_valid(soldier), false, "still there")
	check(Global.score, 10, "score")

func test_archer_dies_in_one_hit() -> void:
	var archer: Enemy = add_enemy(ARCHER, Vector2(-300, 100))
	archer.take_damage(1)
	check(archer.dead, true, "dead")
	await frames(60)
	check(Global.score, 15, "score")

func test_boss_shows_his_health() -> void:
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(-300, 100))
	boss.take_damage(60)
	check(boss.health, 90, "health")
	check(boss.get_node("health_bar").value, 90.0, "health bar")
	boss.take_damage(90)
	await frames(120)
	check(Global.score, 50, "score")

func test_soldier_hurts_the_player() -> void:
	add_enemy(SOLDIER, Vector2(-30, 10))
	await frames(80)
	check(Global.health, 96, "health after one hit")

func test_archer_shoots() -> void:
	add_enemy(ARCHER, Vector2(-150, 60))
	await frames(170)
	check(Global.health, 95, "health after one arrow")

func test_arrow_hit_is_shown() -> void:
	spawner.stop()
	var hits: Callable = func() -> Array: return player.get_children().filter(func(child: Node) -> bool: return child is ArrowHit)
	player.take_arrow(5, Vector2.RIGHT)
	check(Global.health, 95, "health")
	check(hits.call().size(), 1, "effect")
	check(hits.call()[0].get_child(0).text, "-5", "number")
	check(player.hero.modulate, ArrowHit.RED, "red flash")
	await frames(90)
	check(hits.call().size(), 0, "effect afterwards")
	check(player.hero.modulate, Color.WHITE, "color afterwards")
	check(player.get_node("Camera2D").offset, Vector2.ZERO, "camera afterwards")

func test_eyes_are_known_in_every_frame() -> void:
	var frames_of_hero: SpriteFrames = player.hero.sprite_frames
	for animation: String in frames_of_hero.get_animation_names():
		if animation.contains("side") or animation.contains("front"):
			check(HeroPoses.EYES[animation].size(), frames_of_hero.get_frame_count(animation), "eyes in " + animation)

func test_damage_up_glows() -> void:
	spawner.stop()
	await frames(5)
	check(player.hero.sword.self_modulate, Color.WHITE, "sword without DAMAGE UP")
	Global.damage += 20
	await frames(40)
	check(player.hero.sword.self_modulate.r > 1.5, true, "sword with DAMAGE UP")
	Global.damage -= 20
	await frames(40)
	check(player.hero.sword.self_modulate, Color.WHITE, "sword afterwards")

#as far as the screen shows: wider than high
func test_archer_finishes_his_shot() -> void:
	spawner.stop()
	player.position = Vector2(600, 400)
	var archer: Enemy = add_enemy(ARCHER, Vector2(-200, 0))
	var waited: int = 0
	while not archer.attacking() and waited < 120:
		await frames(1)
		waited += 1
	check(archer.attacking(), true, "draws his bow")
	var place: Vector2 = archer.position
	player.position += Vector2(550, 0) #far out of his range
	await frames(30)
	check(archer.in_reach, false, "player in his range")
	check(archer.attacking(), true, "still draws his bow")
	check(archer.position.distance_to(place) < 2, true, "stands while he draws")
	await frames(45)
	var arrows: Array = level.get_node("ysort").get_children().filter(func(node: Node) -> bool: return node is Arrow)
	check(arrows.size(), 1, "arrows")
	await frames(30)
	check(archer.position.x > place.x + 10, true, "follows him afterwards")
	#a stun still stops him
	archer.attack()
	archer.stun(1, Vector2.ZERO)
	check(archer.attacking(), false, "draws his bow while stunned")

func test_archer_range() -> void:
	player.position = Vector2(600, 400)
	for offset: Vector2 in [Vector2(-450, 0), Vector2(0, 450)]:
		var archer: Enemy = add_enemy(ARCHER, offset)
		for i in 600:
			await frames(1)
			if archer.in_reach:
				break
		var distance: float = archer.position.distance_to(player.position)
		check_near(distance, 310 if offset.y == 0 else 190, 25, "distance when he shoots, from %s" % offset)
		archer.free()

#--- Player ---

func test_attack_costs_energy_and_hits_once() -> void:
	player.hero.face(Vector2.LEFT)
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(-45, 10))
	await frames(3)
	await press("attack")
	await frames(15)
	check(Global.energy, 95, "energy")
	check(boss.health, 135, "boss health")
	await frames(10)
	await press("attack")
	await frames(15)
	check(boss.health, 120, "boss health after a second hit in the same place")

func test_no_attack_without_energy() -> void:
	Global.energy = 4
	await press("attack")
	check(player.hero.swinging(), false, "swinging")
	check(Global.energy, 4, "energy")
	check(player.get_node("no_energy_icon").visible, true, "no energy icon")

func test_every_direction_uses_its_hitbox() -> void:
	var expected: Dictionary = {Vector2.LEFT: "sword_hitbox_side_left", Vector2.RIGHT: "sword_hitbox_side_right",
		Vector2.UP: "sword_hitbox_up", Vector2.DOWN: "sword_hitbox_down"}
	for side: Vector2 in expected:
		player.hero.face(side)
		check(player.hero.facing(), side, "facing")
		check(String(player.active_hitbox().name), expected[side], "hitbox")

func test_energy_comes_back_steadily() -> void:
	var hud: CanvasLayer = level.get_node("CanvasLayer")
	for rate: int in [1, 3]:
		Global.energy = 50
		Global.rate = rate
		await frames(30)
		var last: int = Global.energy
		var start: int = last
		var bar: float = hud.get_node("energy_bar").value
		var steady: bool = true
		for i in 120:
			await frames(1)
			steady = steady and Global.energy - last <= 1 and hud.get_node("energy_bar").value - bar <= 1
			last = Global.energy
			bar = hud.get_node("energy_bar").value
		check(steady, true, "one by one")
		check_near(last - start, 4 * rate, 1, "energy in 2 seconds")
	Global.energy = 100
	await frames(90)
	check(hud.get_node("energy_bar").value, 100.0, "bar after a big change")

func test_sprint_is_faster_and_uses_energy() -> void:
	Input.action_press("ui_down")
	Input.action_press("sprint")
	await frames(60)
	check_near(player.velocity.length(), 240, 1, "speed")
	check_near(Global.energy, 92, 3, "energy")

func test_player_dies_once() -> void:
	Global.score = 80
	player.take_damage(200)
	await frames(3)
	check(level.dying, true, "dying")
	check(player.dead, true, "dead")
	check(spawner.get_node("enemy_spawn_1").is_stopped(), true, "spawning stopped")

#--- Powerups ---

func pick_up(kind: int) -> Node2D:
	var powerup: Node2D = POWERUP.instantiate()
	level.get_node("ysort").add_child(powerup)
	powerup.id = kind
	powerup._on_area_entered(null)
	return powerup

func test_powerup_spins_until_picked_up() -> void:
	var powerup: Node2D = POWERUP.instantiate()
	powerup.position = Vector2(5000, 5000)
	level.get_node("ysort").add_child(powerup)
	var icon: PowerupIcon = powerup.get_node("icon")
	var widths: Array = []
	for i in 60:
		await frames(1)
		var width: float = icon.material.get_shader_parameter("width")
		if width not in widths:
			widths.append(width)
	check(widths.size(), 4, "different widths while turning")
	check(icon.get_node("glow").self_modulate, powerup.COLORS[powerup.id], "glow color")
	powerup._on_area_entered(null)
	check(icon.get_node("glow").is_visible_in_tree() or powerup.get_node("shadow").visible, false, "still seen after the pick up")

func test_powerups() -> void:
	Global.health = 50
	pick_up(2)
	check(Global.health, 65, "health")
	Global.energy = 50
	pick_up(1)
	check(Global.rate, 3, "energy rate")
	var damage: Node2D = pick_up(0)
	pick_up(3)
	check(Global.damage, 35, "damage")
	check(Global.speed, 250, "speed")
	await frames(2)
	check(player.get_node("powerup_icon/both").visible, true, "double icon")
	damage._on_buff_timer_timeout()
	await frames(2)
	check(Global.damage, 15, "damage afterwards")
	check(player.get_node("powerup_icon/both").visible, false, "double icon with one powerup left")

func test_powerup_timers() -> void:
	var timers: PowerupTimers = level.get_node("CanvasLayer/powerup_timers")
	check(timers.running(), {}, "timers at the start")
	pick_up(2)
	check(timers.running(), {}, "timers after a health powerup")
	var first: Node2D = pick_up(0)
	pick_up(1)
	pick_up(3)
	await frames(60)
	check(timers.running().keys().size(), 3, "timers")
	check_near(timers.running()[0], 9, 0.1, "seconds left")
	#a second one lasts as long as it says, also when the first is over
	pick_up(0)
	check_near(timers.running()[0], 10, 0.1, "seconds left with a second one")
	check(Global.damage, 55, "damage with two")
	first._on_buff_timer_timeout()
	check(Global.damage, 35, "damage with one left")
	check(timers.running().has(0), true, "timer of the second one")

func test_health_powerup_is_shown() -> void:
	var hud: CanvasLayer = level.get_node("CanvasLayer")
	var effects: Callable = func() -> int: return hud.get_children().filter(func(node: Node) -> bool: return node is HealEffect).size()
	Global.health = 50
	Global.health += 5
	check(effects.call(), 0, "effect without a powerup")
	pick_up(2)
	check(effects.call(), 1, "effect")
	await frames(75)
	check(effects.call(), 0, "effect afterwards")
	check(hud.get_node("heart").scale.is_equal_approx(hud.heart_size), true, "heart has its usual size")
	check(hud.get_node("heart").position.is_equal_approx(hud.heart_place), true, "heart is in its place")

func test_speed_up_makes_him_run() -> void:
	Input.action_press("ui_right")
	await frames(3)
	check(player.hero.animation, &"walk_side", "animation before")
	pick_up(3)
	await frames(3)
	check(player.hero.animation, &"run_side", "animation with SPEED UP")
	await frames(30)
	check(Global.energy, 100, "energy, running is free")
	Input.action_release("ui_right")
	await frames(3)
	check(player.hero.animation, &"idle_side", "animation standing still")

#--- Difficulty ---

func test_difficulty_follows_the_score() -> void:
	await frames(2)
	check(spawner.tier_index, 0, "tier at the start")
	Global.score = 500
	await frames(2)
	check(spawner.tier_index, 2, "tier at 500")
	check(Global.damage, 20, "damage at 500")
	check(spawner.get_node("enemy_spawn_4").is_stopped(), false, "fourth spawn point used")
	Global.score = 2100
	await frames(2)
	check(spawner.endless_level, 2, "endless level at 2100")
	check(spawner.boss_health, 390, "boss health at 2100")

func test_new_tier_keeps_damage_up() -> void:
	await frames(2)
	pick_up(0)
	Global.score = 500
	await frames(2)
	check(Global.damage, 40, "damage")

func test_enemy_limits() -> void:
	for i in 60:
		spawner.spawn_soldier("Marker2D")
		spawner.spawn_boss("Marker2D2")
		spawner.spawn_archer()
	check(get_tree().get_nodes_in_group("soldiers").size(), spawner.MAX_SOLDIERS, "soldiers")
	check(get_tree().get_nodes_in_group("bosses").size(), spawner.MAX_BOSSES, "bosses")
	check(get_tree().get_nodes_in_group("archers").size(), spawner.MAX_ARCHERS, "archers")

#--- Map changes and events ---

func test_tiers_change_the_map() -> void:
	var changes: MapChanges = level.get_node("map_changes")
	check(MapChanges.LIGHTS.size(), spawner.TIERS.size(), "lights")
	await frames(5)
	check(level.get_node("ysort/campfire").visible, true, "campfire at the start")
	check(changes.get_node("fog").visible, false, "fog at the start")
	Global.score = spawner.TIERS[1].score
	await frames(2)
	check(level.get_node("CanvasLayer/event_announce").visible, false, "message in the second tier")
	Global.score = spawner.TIERS[2].score
	await frames(2)
	check(changes.get_node("fog").visible, true, "fog in the third tier")
	check(level.get_node("CanvasLayer/event_announce").visible, false, "message about the fog")
	check(changes.fence_broken, false, "fence in the third tier")
	check(level.get_node("ysort/campfire").visible, true, "campfire in the third tier")
	Global.score = spawner.TIERS[4].score
	await frames(2)
	await scene_over()
	await frames(200)
	check(changes.fence_broken, true, "fence in the last tier")
	check(level.get_node("ysort/campfire").visible, false, "campfire in the last tier")
	check(changes.get_node("light").color.is_equal_approx(MapChanges.LIGHTS[4]), true, "light in the last tier")
	var screen: Control = await reach_endless(20)
	while screen.visible:
		screen.open_time = 1
		screen.choose(0)
	await frames(200)
	check(changes.get_node("light").color.is_equal_approx(MapChanges.LAST_LIGHT), true, "light in endless levels")

func test_fence_scene() -> void:
	spawner.stop()
	spawner.set_process(true)
	var scene: FenceScene = level.get_node("fence_scene")
	var camera: Camera2D = player.get_node("Camera2D")
	player.position = Vector2(500, 450)
	var enemy: Enemy = add_enemy(SOLDIER, Vector2(200, 0))
	Global.score = spawner.TIERS[3].score
	await frames(3)
	check(scene.playing, true, "scene")
	check(get_tree().paused, true, "game frozen")
	check(Global.music().can_process(), true, "music during the scene")
	check(level.get_node("CanvasLayer").visible, false, "bars and buttons during the scene")
	check(level.get_node("map_changes").fence_broken, false, "fence before the camera is there")
	var before: Vector2 = enemy.position
	var broken_in_view: bool = false
	var seconds: float = 0.0
	while scene.playing:
		await get_tree().process_frame
		seconds += 1.0 / 60
		if level.get_node("map_changes").fence_broken and not broken_in_view:
			var current: Camera2D = get_viewport().get_camera_2d()
			var seen: Rect2 = Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size / current.zoom)
			seen.position = current.get_screen_center_position() - seen.size / 2
			check(seen.encloses(MapChanges.GAP), true, "fence on the screen when it breaks")
			broken_in_view = true
	check(broken_in_view, true, "fence broke")
	check(seconds < 6, true, "short")
	check_near(enemy.position.distance_to(before), 0, 2, "how far the enemy went")
	var soldiers: Array = get_tree().get_nodes_in_group("soldiers")
	check(soldiers.size(), FenceScene.SOLDIERS.size(), "soldiers that came in")
	var places: Array = soldiers.map(func(soldier: Enemy) -> Vector2: return soldier.position)
	check(places[0].y > -60, true, "the first are inside")
	check(get_viewport().get_camera_2d(), camera, "camera afterwards")
	check(get_tree().paused, false, "still frozen")
	check(level.get_node("CanvasLayer").visible, true, "bars and buttons afterwards")
	check(level.get_node("map_changes").can_process(), true, "map changes")
	await frames(240)
	for i in soldiers.size():
		check(soldiers[i].position.y > places[i].y + 60, true, "soldier %d goes on to the player" % i)

func test_house_burns_in_endless() -> void:
	spawner.stop()
	spawner.set_process(true)
	var fire: HouseFire = level.get_node("ysort/house/fire")
	var scene: HouseScene = level.get_node("house_scene")
	var screen: Control = level.get_node("CanvasLayer/level_up")
	check(HouseFire.FLAMES.all(func(flame: Array) -> bool: return flame[2] >= 0), true, "times")
	level.get_node("map_changes").fence_broken = true
	spawner.tier_index = spawner.TIERS.size() - 1
	Global.score = spawner.TIERS[-1].score + 100
	await frames(3)
	check(scene.playing or fire.burning, false, "house in the last tier")
	Global.score = spawner.TIERS[-1].score + spawner.ENDLESS_STEP
	await frames(3)
	check(scene.playing, true, "scene at the first endless level")
	check(get_tree().paused, true, "game frozen")
	check(fire.burning, false, "fire before the camera is there")
	var seen: bool = false
	var seconds: float = 0.0
	while scene.playing:
		await get_tree().process_frame
		seconds += 1.0 / 60
		if fire.burning and not seen:
			seen = true
			check(screen.visible, false, "upgrades during the scene")
			check(get_viewport().get_camera_2d().get_screen_center_position().distance_to(level.get_node("ysort/house").position) < 60, true, "house on the screen")
	check(seen, true, "burning")
	check(seconds < 6, true, "short")
	check(screen.visible, true, "upgrades after the scene")
	while screen.visible:
		screen.open_time = 1
		screen.choose(0)
	check(get_viewport().get_camera_2d(), player.get_node("Camera2D"), "camera afterwards")
	var before: float = fire.time
	await frames(30)
	check(fire.time > before, true, "burns on")
	Global.score += spawner.ENDLESS_STEP
	await frames(3)
	check(scene.playing, false, "scene at the next level")

func test_soldiers_stop_before_a_player_at_the_fence() -> void:
	spawner.stop()
	player.position = Vector2(1072, -60)
	level.get_node("fence_scene").play()
	await scene_over()
	for soldier: Enemy in get_tree().get_nodes_in_group("soldiers"):
		check(soldier.position.y < player.position.y - 60, true, "room for the player")

func test_only_enemies_use_the_broken_fence() -> void:
	spawner.stop()
	player.position = Vector2(1072, 40)
	var early: Enemy = spawner.add_soldier(Vector2(1072, -186))
	await frames(300)
	check(early.position.y < -100, true, "stays outside while the fence stands")
	level.get_node("map_changes").break_fence()
	var late: Enemy = spawner.add_soldier(Vector2(1040, -186))
	late.speed = 100
	await frames(200)
	check(late.position.y > -60, true, "comes in through the gap")
	early.free()
	late.free()
	Input.action_press("ui_up")
	await frames(200)
	Input.action_release("ui_up")
	check(player.position.y > -110, true, "player stays inside")

func test_events_come_one_after_another() -> void:
	var events: MapEvents = level.get_node("map_events")
	spawner.stop()
	player.set_process(false)
	var seen: Array = []
	for i in 3:
		events.time = 0
		await frames(2)
		check(events.phase, MapEvents.Phase.WARNING, "warned first")
		check(level.get_node("CanvasLayer/event_announce").visible, true, "warning shown")
		seen.append(events.kind)
		events.time = 0
		await frames(2)
		check(events.phase, MapEvents.Phase.RUNNING, "started")
		events.finish()
	seen.sort()
	check(seen, MapEvents.Kind.values(), "every kind once")
	for kind: int in MapEvents.Kind.values():
		var round_time: float = MapEvents.PAUSE + MapEvents.WARNING + MapEvents.TIMES[kind]
		check(round_time >= 55 and round_time <= 66, true, "about once a minute")

func test_ambush() -> void:
	var events: MapEvents = level.get_node("map_events")
	for side: String in MapEvents.SIDES:
		events.warn(MapEvents.Kind.AMBUSH)
		events.side = side
		check(spawner.get_node("enemy_spawn_1").paused, true, "usual soldiers wait")
		events.start()
		await frames(2)
		var soldiers: Array = get_tree().get_nodes_in_group("soldiers")
		var archers: Array = get_tree().get_nodes_in_group("archers")
		check(soldiers.size(), MapEvents.AMBUSH_SOLDIERS, "soldiers from the " + side)
		check(archers.size(), MapEvents.AMBUSH_ARCHERS, "archers from the " + side)
		var group: Array = soldiers + archers
		for enemy: Enemy in group:
			check(enemy.elite and enemy.eyes.burning, true, "burning eyes")
			check(enemy.speed, Enemy.ELITE_SPEED, "speed")
		var before: Array = group.map(func(enemy: Enemy) -> float: return enemy.position.distance_to(player.position))
		await frames(120)
		for i in group.size():
			var closer: bool = group[i].position.distance_to(player.position) < before[i] - 60
			check(closer or group[i].in_reach, true, "%s from the %s gets closer" % [group[i].name, side])
			group[i].free()
		events.finish()
		check(spawner.get_node("enemy_spawn_1").paused, false, "usual soldiers go on")
	#never more than the limit, the others wait for room
	for i in spawner.MAX_SOLDIERS - 2:
		spawner.add_soldier(Vector2(5000 + i * 100, 5000))
	for i in spawner.MAX_ARCHERS - 1:
		spawner.add_archer(Vector2(5000 + i * 100, 6000))
	events.warn(MapEvents.Kind.AMBUSH)
	events.start()
	await frames(3)
	check(get_tree().get_nodes_in_group("soldiers").size(), spawner.MAX_SOLDIERS, "soldiers when it is crowded")
	check(get_tree().get_nodes_in_group("archers").size(), spawner.MAX_ARCHERS, "archers when it is crowded")
	check(events.soldiers_to_come, MapEvents.AMBUSH_SOLDIERS - 2, "soldiers that wait")
	check(events.archers_to_come, MapEvents.AMBUSH_ARCHERS - 1, "archers that wait")

func test_elites() -> void:
	for scene: PackedScene in [spawner.SOLDIER, ARCHER]:
		var usual: Enemy = add_enemy(scene, Vector2(5000, 5000))
		check(usual.eyes, null, "eyes of a usual enemy")
		usual.free()
		var elite: Enemy = add_enemy(scene, Vector2(-450, 60))
		elite.become_elite()
		for animation: String in elite.sprite.sprite_frames.get_animation_names():
			if animation.contains("dead") or animation.contains("back"):
				continue
			check(elite.eye_places[animation].size(), elite.sprite.sprite_frames.get_frame_count(animation), "eyes in " + animation)
		await frames(3)
		check(elite.sprite.speed_scale > 1, true, "faster legs")
		elite.attack()
		check(elite.sprite.speed_scale, 1.0, "speed of the attack")
		elite.die()
		check(elite.eyes.burning, false, "eyes after he died")
		elite.free()

func test_elite_arrow() -> void:
	var archer: Enemy = add_enemy(ARCHER, Vector2(-250, 60))
	archer.become_elite()
	archer._on_damage_rate_timeout()
	var arrows: Array = level.get_node("ysort").get_children().filter(func(node: Node) -> bool: return node is Arrow)
	check(arrows.size(), 1, "arrows")
	check(arrows[0].speed, Arrow.ELITE_SPEED, "speed of the arrow")

func test_arrow_rain_is_heard() -> void:
	var events: MapEvents = level.get_node("map_events")
	var sound: AudioStreamPlayer = events.get_node("arrow_rain")
	check(sound.playing, false, "sound before")
	events.warn(MapEvents.Kind.ARROWS)
	events.start()
	await frames(3)
	check(sound.playing, true, "sound of the volley")
	check(sound.stream.get_length() > ArrowMark.WARNING, true, "sound lasts until the arrows land")
	events.stop()
	check(sound.playing, false, "sound after he died")

func test_arrow_rain_can_be_dodged() -> void:
	var events: MapEvents = level.get_node("map_events")
	spawner.stop()
	player.position = Vector2(600, 400)
	await frames(2)
	for dodge: bool in [false, true]:
		Global.health = 100
		events.add_mark(player.position + ArrowMark.FEET)
		await frames(20)
		if dodge:
			Input.action_press("ui_right") #walking is enough
		await frames(70)
		Input.action_release("ui_right")
		check(Global.health, 100 if dodge else 100 - MapEvents.ARROW_DAMAGE, "health, dodged: %s" % dodge)
		await frames(60)
	check(get_tree().get_nodes_in_group("arrow_marks").size(), 0, "marks left")

func test_supply_drop() -> void:
	var events: MapEvents = level.get_node("map_events")
	spawner.stop()
	player.position = Vector2(600, 400)
	events.warn(MapEvents.Kind.SUPPLIES)
	events.start()
	var guard: Enemy = get_tree().get_first_node_in_group("bosses")
	var place: Vector2 = guard.position
	check(events.pointer.visible, true, "arrow to the crate")
	await frames(90)
	check(guard.position.distance_to(place) < 5, true, "guard stays")
	guard.take_damage(1)
	await frames(60)
	check(guard.position.distance_to(place) > 5, true, "guard fights after a hit")
	guard.free()
	player.hero.face(Vector2.LEFT)
	player.position = events.crate.position + Vector2(20, 0)
	await frames(30)
	check(events.crate.hits_left, SupplyCrate.HITS, "hits left after walking into it")
	for i in SupplyCrate.HITS:
		check(is_instance_valid(events.crate), true, "crate before hit %d" % (i + 1))
		await press("attack")
		await frames(30)
	var powerups: Array = level.get_node("ysort").get_children().filter(func(node: Node) -> bool: return node.scene_file_path == POWERUP.resource_path)
	check(powerups.size(), 2, "powerups in the crate")
	check(powerups[0].id, 2, "one of them is health")
	check(events.phase, MapEvents.Phase.PAUSE, "over once the crate is open")
	check(events.pointer.visible, false, "arrow is gone")

func test_cleave_breaks_the_crate() -> void:
	var events: MapEvents = level.get_node("map_events")
	spawner.stop()
	player.position = Vector2(600, 400)
	events.warn(MapEvents.Kind.SUPPLIES)
	events.start()
	get_tree().get_first_node_in_group("bosses").free()
	await frames(60)
	player.position = events.crate.position + Vector2(120, 0)
	player.hero.face(Vector2.LEFT)
	player.cleave.uses_mouse = false
	await press("cleave")
	await press("attack")
	await frames(60)
	check(is_instance_valid(events.crate), false, "crate after a cleave")

class PauseCounter extends Node:
	var pauses: int = 0
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PAUSED:
			pauses += 1

#a paused song would start again in the browser
func test_music_plays_through_a_scene() -> void:
	var counter: PauseCounter = PauseCounter.new()
	Global.music().add_child(counter)
	Global.freeze(true)
	check(get_tree().paused, true, "game during the scene")
	Global.freeze(false)
	check(get_tree().paused, false, "game after the scene")
	check(counter.pauses, 0, "pauses of the music")
	get_tree().paused = true
	check(counter.pauses, 1, "the pause menu still pauses it")
	get_tree().paused = false
	counter.free()

func test_supplies_can_be_reached() -> void:
	spawner.stop()
	var soldier: Enemy = spawner.add_soldier(Vector2(600, 400))
	var routes: EnemyRoutes = level.get_node("ysort/routes")
	await frames(2)
	for place: Vector2 in MapEvents.DROPS + [Vector2(1072, 0)]:
		check(routes.is_clear(soldier, place) or not routes.find(soldier, place).is_empty(), true, "way to %s" % place)

func test_death_ends_the_event() -> void:
	var events: MapEvents = level.get_node("map_events")
	events.warn(MapEvents.Kind.ARROWS)
	events.start()
	await frames(3)
	check(get_tree().get_nodes_in_group("arrow_marks").size() > 0, true, "marks")
	events.stop()
	await frames(3)
	check(get_tree().get_nodes_in_group("arrow_marks").size(), 0, "marks after death")
	check(events.is_processing(), false, "more events")

func test_pointer_stays_clear_of_the_hud() -> void:
	var hud: Node = level.get_node("CanvasLayer")
	for thing: String in ["stats_panel", "score_panel", "cleave_icon", "dash_icon", "shockwave_icon", "event_announce"]:
		check(EdgePointer.FREE.intersects(hud.get_node(thing).get_rect()), false, "pointer over " + thing)

func test_low_health_turns_the_edges_red() -> void:
	var edges: CanvasItem = level.get_node("atmosphere/low_health")
	spawner.stop()
	await frames(3)
	check(edges.visible, false, "red with full health")
	Global.health = 25
	await frames(60)
	check(edges.visible, true, "red with 25 health")
	var weak: float = 0.0
	for i in 120:
		await frames(1)
		weak = maxf(weak, edges.modulate.a)
	Global.health = 5
	var strong: float = 0.0
	for i in 120:
		await frames(1)
		strong = maxf(strong, edges.modulate.a)
	check(strong > weak, true, "stronger with less health")
	Global.health = 80
	await frames(60)
	check(edges.visible, false, "red after healing")

#--- Level up ---

func reach_endless(endless_level: int) -> Control:
	spawner.set_process(true)
	Global.score = spawner.TIERS[-1].score + spawner.ENDLESS_STEP * endless_level
	for i in 3:
		await get_tree().process_frame
	await scene_over()
	return level.get_node("CanvasLayer/level_up")

func scene_over() -> void:
	while level.get_node("fence_scene").playing or level.get_node("house_scene").playing:
		await get_tree().process_frame

func test_level_up_waits_for_a_choice() -> void:
	var screen: Control = await reach_endless(1)
	check(screen.visible, true, "level up at the first endless level")
	check(get_tree().paused, true, "game paused")
	var message: Label = level.get_node("CanvasLayer/event_announce")
	check(message.modulate.a, 0.0, "message behind the title")
	check(Global.music().can_process(), true, "music during the choice")
	check(screen.ids.size(), 3, "choices")
	check(screen.ids[0] != screen.ids[1] and screen.ids[1] != screen.ids[2] and screen.ids[0] != screen.ids[2], true, "all different")
	screen.choose(0)
	check(screen.visible, true, "a choice right away doesn't count")
	Input.action_press("pause.unpause")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("pause.unpause")
	check(get_tree().paused, true, "paused after the pause key")
	screen.open_time = 1
	screen.choose(0)
	check(message.modulate.a, 1.0, "message after the choice")
	level._on_pause_pressed()
	check(Global.music().can_process(), false, "music in the pause menu")
	level._on_resume_button_pressed()
	check(Global.upgrades.size(), 1, "upgrades")
	check(screen.visible, false, "screen after the choice")
	check(get_tree().paused, false, "paused after the choice")

func test_two_levels_give_two_choices() -> void:
	var screen: Control = await reach_endless(2)
	for i in 2:
		check(screen.visible, true, "choice %d" % (i + 1))
		screen.open_time = 1
		screen.choose(0)
	check(screen.visible, false, "after both")
	check(get_tree().paused, false, "paused after both")

func test_no_level_up_for_the_dead() -> void:
	Global.health = 0
	var screen: Control = await reach_endless(1)
	check(screen.visible, false, "level up")
	check(get_tree().paused, false, "paused")

func test_level_up_texts_fit() -> void:
	TextServerManager.get_primary_interface().font_set_global_oversampling(1)
	var screen: Control = level.get_node("CanvasLayer/level_up")
	for id: String in Upgrades.LIST:
		screen.ids = [id]
		screen.add_card(0, Vector2.ZERO)
	screen.show()
	await get_tree().process_frame
	for label: Label in screen.find_children("*", "Label", true, false):
		check(label.get_line_count() * label.get_line_height() <= label.size.y + 1, true, "room for '%s'" % label.text)
	screen.hide()

func test_upgrades() -> void:
	spawner.stop()
	level.get_node("map_events").stop()
	await frames(2)
	pick_up(0)
	Upgrades.take("damage")
	check(Global.base_damage, 20, "base damage")
	check(Global.damage, 40, "damage with DAMAGE UP")
	Upgrades.take("speed")
	check(Global.speed, 162, "speed")
	check(Global.speed_boosted(), false, "running without SPEED UP")
	Upgrades.take("saver")
	Upgrades.take("saver")
	Global.energy = 100
	for i in 10:
		player.use_energy(Player.ATTACK_COST)
	check(Global.energy, 65, "energy after ten attacks, 30% saved")
	Upgrades.take("energy")
	Global.energy = 50
	Global.health = 50
	Upgrades.take("health")
	await frames(242)
	check_near(Global.energy, 62, 1, "energy after 4 seconds")
	check(Global.health, 52, "health after 4 seconds")
	Upgrades.take("cooldown")
	Global.energy = 100
	player.cleave.start_charging()
	check(player.cleave.cooldown, 26.0, "cleave cooldown")
	Global.reset()
	check(Global.upgrades.size(), 0, "upgrades in the next run")

func test_max_health_upgrade() -> void:
	spawner.stop()
	Global.health = 60
	Upgrades.take("max_health")
	check(Global.health, 80, "health")
	Global.health = 500
	check(Global.health, 120, "full health")
	var bar: Node = level.get_node("CanvasLayer/health_bar")
	check(bar.max_value, 120.0, "length of the bar")
	check(bar.get_node("Label").text, "120/120", "text on the bar")
	var energy: Node = level.get_node("CanvasLayer/energy_bar")
	await frames(2)
	var middle: Vector2 = bar.get_node("Label").get_global_rect().get_center()
	check_near(middle.x, bar.get_global_rect().get_center().x, 1, "middle of the text")
	check_near(middle.y, energy.get_node("Label2").get_global_rect().get_center().y, 2, "height of both texts")
	Global.reset()
	check(Global.health, 100, "health in the next run")

func test_used_up_upgrades_are_not_offered() -> void:
	for id: String in Upgrades.LIST:
		for i in Upgrades.LIST[id].most:
			if id != "damage":
				Upgrades.take(id)
	check(Upgrades.pick(3), ["damage"], "left to choose")
	check(Upgrades.energy_cost(Upgrades.count("saver")) > 0, true, "attacks still cost energy")

#--- Cleave ---

func test_cleave_hits_everything_in_front() -> void:
	player.hero.face(Vector2.LEFT)
	player.cleave.uses_mouse = false
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(-130, 0))
	var behind: Enemy = add_enemy(MINI_BOSS, Vector2(200, 0))
	await press("cleave")
	check(player.cleave.aiming, true, "aiming")
	check(Global.energy, 100, "energy while aiming")
	await press("attack")
	check(player.cleave.charging(), true, "charging")
	check(Global.energy, 70, "energy")
	await frames(60)
	check(boss.health, 105, "health in front")
	check(behind.health, 150, "health behind")
	check(player.cleave.cooldown > 25, true, "cooling down")

func test_cleave_heals() -> void:
	player.hero.face(Vector2.LEFT)
	player.cleave.uses_mouse = false
	Global.health = 50
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(-150, 0))
	var soldier: Enemy = add_enemy(SOLDIER, Vector2(-120, 50))
	for enemy: Enemy in [boss, soldier]:
		enemy.set_physics_process(false)
	await press("cleave")
	await press("attack")
	await frames(60)
	check(boss.health, 105, "boss health")
	check(Global.health, 56, "health, 10% of 45 from the boss and the 15 the soldier had")
	check(player.get_node("cleave_note").text, "+6", "note")

func test_energy_powerup_halves_the_cooldown() -> void:
	var cleave: Cleave = player.cleave
	cleave.cooldown = 20
	await frames(60)
	check_near(cleave.cooldown, 19, 0.1, "cooldown after a second")
	var powerup: Node2D = pick_up(1) #with full energy
	await frames(60)
	check_near(cleave.cooldown, 17, 0.1, "cooldown after a second with the powerup")
	powerup._on_buff_timer_timeout()
	await frames(60)
	check_near(cleave.cooldown, 16, 0.1, "cooldown after the powerup")

func test_cleave_needs_energy() -> void:
	Global.energy = 20
	await press("cleave")
	check(player.cleave.busy(), false, "aiming")
	check(player.get_node("cleave_note").text, "NEEDS 30 ENERGY", "note")

func test_dash_is_locked_at_first() -> void:
	spawner.stop()
	var start: Vector2 = player.position
	await press("dash")
	check(player.dash.active(), false, "dash")
	check(player.get_node("cleave_note").text, "LOCKED", "note")
	check(Global.energy, 100, "energy")
	await frames(20)
	check(player.position, start, "place")
	Upgrades.take("dash")
	check(player.dash.locked(), false, "locked after the upgrade")

func test_dash_upgrades() -> void:
	check(Upgrades.describe("dash").size(), 2, "only a text for the first one")
	for cooldown: float in [8.0, 6.5, 5.0, 3.5]:
		Upgrades.take("dash")
		check(Upgrades.dash_cooldown(Upgrades.count("dash")), cooldown, "cooldown")
	for i in 20:
		check("dash" in Upgrades.pick(3), false, "dash offered again")

func test_dash_goes_through_enemies() -> void:
	spawner.stop()
	level.get_node("map_events").stop()
	Upgrades.take("dash")
	player.position = Vector2(700, 60)
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(70, 34))
	boss.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE #still solid
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	await frames(3)
	check(player.test_move(player.global_transform, Vector2(140, 0)), true, "the boss is in the way")
	var before: int = boss.health
	Input.action_press("ui_right")
	await press("dash")
	Input.action_release("ui_right")
	check(player.dash.active(), true, "dashing")
	check(Global.energy, 85, "energy")
	player.take_damage(50)
	check(Global.health, 100, "health when hit during the dash")
	check(player.get_node("arrow_hitbox").collision_layer, 0, "arrows can hit")
	while player.dash.active():
		await get_tree().process_frame
	check_near(player.position.x, 880, 3, "place behind the boss")
	check(boss.health, before, "health of the boss")
	player.take_damage(5)
	check(Global.health, 95, "health when hit afterwards")
	check(player.get_node("arrow_hitbox").collision_layer, 256, "arrows can hit again")
	await frames(10)
	check(player.get_collision_exceptions().size(), 0, "enemies that let him through")
	await press("dash")
	check(player.dash.active(), false, "dash during the cooldown")

func test_dash_does_not_push_enemies() -> void:
	spawner.stop()
	level.get_node("map_events").stop()
	player.position = Vector2(700, 60)
	var enemies: Array = [add_enemy(MINI_BOSS, Vector2(70, 34)), add_enemy(SOLDIER, Vector2(130, 6)), add_enemy(ARCHER, Vector2(190, 0))]
	await frames(3)
	var before: Array = enemies.map(func(enemy: Enemy) -> Vector2: return enemy.position)
	player.dash.start(Vector2.RIGHT)
	while player.dash.active():
		await get_tree().process_frame
	check_near(player.position.x, 880, 3, "place of the player")
	for i in enemies.size(): #they still walk a bit
		check(enemies[i].position.distance_to(before[i]) < 20, true, "enemy %d stays, moved %d" % [i, enemies[i].position.distance_to(before[i])])

func test_dash_can_end_in_an_enemy() -> void:
	spawner.stop()
	level.get_node("map_events").stop()
	player.position = Vector2(700, 60)
	var boss: Enemy = add_enemy(MINI_BOSS, Vector2(180, 34))
	boss.disable_mode = CollisionObject2D.DISABLE_MODE_KEEP_ACTIVE #still solid
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	await frames(3)
	player.dash.start(Vector2.RIGHT)
	while player.dash.active():
		await get_tree().process_frame
	await frames(5)
	check(player.get_collision_exceptions().size(), 1, "free to walk out")
	Input.action_press("ui_left")
	await frames(60)
	check(player.get_collision_exceptions().size(), 0, "blocked once he is out")

func test_dash_stops_at_walls() -> void:
	spawner.stop()
	Upgrades.take("dash")
	var wall: StaticBody2D = StaticBody2D.new()
	wall.collision_layer = 32
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(8, 300)
	wall.add_child(shape)
	player.position = Vector2(700, 60)
	wall.position = Vector2(780, 60)
	level.get_node("ysort").add_child(wall)
	await frames(3)
	player.dash.start(Vector2.RIGHT)
	while player.dash.active():
		await get_tree().process_frame
	check(player.position.x < 780, true, "in front of the wall")

func test_shockwave_is_locked_at_first() -> void:
	spawner.stop()
	await press("shockwave")
	check(player.shockwave.active(), false, "shockwave")
	check(Global.energy, 100, "energy")
	check(player.get_node("cleave_note").text, "LOCKED", "note")
	check(Upgrades.describe("shockwave").size(), 2, "only a text for the first one")
	for cooldown: float in [20.0, 16.0, 12.0, 8.0]:
		Upgrades.take("shockwave")
		check(Upgrades.shockwave_cooldown(Upgrades.count("shockwave")), cooldown, "cooldown")
	check(player.shockwave.locked(), false, "locked after the upgrade")

func test_shockwave_throws_back_and_stuns() -> void:
	spawner.stop()
	Upgrades.take("shockwave")
	player.position = Vector2(600, 480)
	var enemies: Array = [add_enemy(SOLDIER, Vector2(-60, 0)), add_enemy(ARCHER, Vector2(80, 0)),
		add_enemy(MINI_BOSS, Vector2(0, 100)), add_enemy(SOLDIER, Vector2(300, 0))]
	await frames(3)
	var before: Array = enemies.map(func(enemy: Enemy) -> Vector2: return enemy.position)
	var health: Array = enemies.map(func(enemy: Enemy) -> int: return enemy.health)
	await press("shockwave")
	check(player.shockwave.active(), true, "shockwave")
	check(Global.energy, 75, "energy")
	check(player.shockwave.charging(), true, "charging")
	while player.shockwave.charging():
		check(enemies[0].stunned > 0, false, "stunned before the thrust")
		await get_tree().process_frame
	check(player.hero.sword.modulate, Color.WHITE, "sword after charging")
	check(player.shockwave.get_node("boom").playing, true, "sound of the thrust")
	before = enemies.map(func(enemy: Enemy) -> Vector2: return enemy.position)
	Global.health = 100
	await frames(37)
	var pushed: Array = []
	for i in 4:
		pushed.append(enemies[i].position.distance_to(before[i]))
		check(enemies[i].health, health[i], "health of enemy %d" % i)
		check(enemies[i].stunned > 0, i < 3, "enemy %d stunned" % i)
	check(pushed[0] > 60, true, "soldier thrown back, %s" % pushed[0])
	check(pushed[1] > 60, true, "archer thrown back, %s" % pushed[1])
	check(pushed[2] > 20 and pushed[2] < pushed[0], true, "the commander is heavier, %s" % pushed[2])
	var places: Array = enemies.map(func(enemy: Enemy) -> Vector2: return enemy.position)
	await frames(25)
	check_near(enemies[0].position.distance_to(places[0]), 0, 1, "stunned soldier stays")
	check(Global.health, 100, "health of the player")
	await frames(60)
	check(enemies[0].stunned > 0, false, "stunned after 1.5 seconds")
	check(enemies[0].position.distance_to(player.position) < places[0].distance_to(player.position) - 5, true, "comes back")
	await press("shockwave")
	check(player.shockwave.active(), false, "during the cooldown")

func test_shockwave_charge_makes_him_slow() -> void:
	spawner.stop()
	player.position = Vector2(500, 450)
	var start: float = player.position.x
	player.shockwave.start()
	Input.action_press("ui_right")
	while player.shockwave.charging():
		await get_tree().process_frame
	var charged: float = player.position.x
	check_near(charged - start, Global.speed * 0.5 * Shockwave.WINDUP, 8, "way while charging")
	await frames(10)
	Input.action_release("ui_right")
	check_near(player.position.x, charged, 3, "stands with the sword in the ground")

func test_charging_can_be_heard() -> void:
	spawner.stop()
	for skill: Node in [player.cleave, player.shockwave]:
		var sound: AudioStreamPlayer = skill.get_node("charge_sound")
		check_near(sound.stream.get_length(), Cleave.WINDUP, 0.01, "length of the sound")
		check(sound.playing, false, "sound before charging")
		if skill is Cleave:
			skill.start_charging()
		else:
			skill.start()
		check(sound.playing, true, "sound while charging")
		skill.stop()
		check(sound.playing, false, "sound when he dies")

func test_stun_stops_attacks() -> void:
	spawner.stop()
	var soldier: Enemy = add_enemy(SOLDIER, Vector2(-30, 10))
	while not soldier.attacking():
		await get_tree().physics_frame
	soldier.stun(1.5, Vector2.ZERO)
	check(soldier.attacking(), false, "attack")
	await frames(80)
	check(Global.health, 100, "health while he is stunned")
	await frames(80)
	check(Global.health, 96, "he attacks again afterwards")

func test_dash_snippet_stays_in_the_picture() -> void:
	var snippet: HeroSnippet = HeroSnippet.new()
	snippet.move = "dash"
	add_child(snippet)
	var furthest: float = 0.0
	var dashes: bool = false
	for i in 200:
		await get_tree().process_frame
		furthest = maxf(furthest, absf(snippet.player.position.x))
		dashes = dashes or snippet.player.dash.active()
	check(dashes, true, "dashes")
	check(furthest < 50, true, "stays in the picture")
	snippet.free()

func test_dash_touch_button() -> void:
	level._on_touch_toggled(true)
	check(level.touch_controls[1].get_node("Base/Dash").action, "dash", "action of the button")
	check(level.touch_controls[1].get_node("Base/Shockwave").action, "shockwave", "action of the shockwave button")

func test_cleave_with_the_touch_pad() -> void:
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = true
	check(level.touch_controls.size(), 2, "touch controls")
	var pad: Control = level.touch_controls[1].get_node("Base/Cleave")
	await get_tree().process_frame
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = pad.center()
	touch.pressed = true
	pad._input(touch)
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.position = pad.center() + Vector2(0, 40)
	pad._input(drag)
	await get_tree().process_frame
	await get_tree().process_frame
	check(player.cleave.aiming, true, "aiming")
	check(player.hero.view, "front", "view")
	touch.pressed = false
	pad._input(touch)
	await get_tree().process_frame
	await get_tree().process_frame
	check(player.cleave.charging(), true, "charging")
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = false
	check(level.touch_controls.size(), 0, "touch controls afterwards")

#--- Touch ---

func tap(button: TouchScreenButton, pressed: bool) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = button.get_global_transform_with_canvas() * (button.texture_normal.get_size() / 2)
	touch.pressed = pressed
	get_viewport().push_input(touch, true) #true: the position is already in the game's 1280x720

func test_every_tap_on_the_touch_button_attacks() -> void:
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = true
	await frames(2)
	var button: TouchScreenButton = level.touch_controls[1].get_node("Base/Tip")
	for energy_left: int in [95, 90]:
		tap(button, true)
		await frames(3)
		check(Global.energy, energy_left, "energy")
		tap(button, false)
		await frames(20)
	check_near(Global.energy, 90, 1, "energy when nothing is pressed") #1 may be regained by now

func touch_at(position: Vector2, pressed: bool, finger: int = 0) -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.position = position
	touch.pressed = pressed
	touch.index = finger
	get_viewport().push_input(touch, true)

func drag_to(position: Vector2) -> void:
	var drag: InputEventScreenDrag = InputEventScreenDrag.new()
	drag.position = position
	get_viewport().push_input(drag, true)

func moving(action: String) -> bool:
	return Input.is_action_pressed(action)

func test_movement_pad_floats_to_the_finger() -> void:
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = true
	await frames(2)
	var base: Control = level.touch_controls[0].get_node("Base")
	var rest: Vector2 = base.get_global_rect().get_center()
	check(rest, Vector2(150, 562), "pad at rest")
	touch_at(Vector2(400, 400), true)
	check(base.get_global_rect().get_center(), Vector2(400, 400), "pad under the finger")
	check(moving("ui_right") or moving("ui_left") or moving("ui_up") or moving("ui_down"), false, "moving before the drag")
	drag_to(Vector2(480, 400))
	check(moving("ui_right"), true, "moving right")
	drag_to(Vector2(320, 400))
	check(moving("ui_left"), true, "moving left")
	check(moving("ui_right"), false, "still moving right")
	touch_at(level.touch_controls[1].get_node("Base/Tip").get_global_transform_with_canvas() * Vector2(50, 50), true, 1)
	await frames(3)
	check(Global.energy, 95, "energy after attacking with a second finger")
	check(moving("ui_left"), true, "moving while attacking")
	touch_at(Vector2(320, 400), false)
	check(moving("ui_left"), false, "moving after letting go")
	check(base.get_global_rect().get_center(), rest, "pad back at rest")
	touch_at(Vector2(700, 400), true)
	check(base.get_global_rect().get_center(), rest, "pad after a touch on the right half")
	touch_at(Vector2(700, 400), false)

func test_movement_pad_at_the_screen_edge() -> void:
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = true
	await frames(2)
	touch_at(Vector2(20, 500), true)
	check(moving("ui_left"), false, "moving before the drag")
	drag_to(Vector2(2, 500))
	check(moving("ui_left"), true, "moving left")
	touch_at(Vector2(2, 500), false)

func test_movement_pad_lets_go_when_paused_or_hidden() -> void:
	level.get_node("CanvasLayer/pause_menu/enable_touch/Touch").button_pressed = true
	await frames(2)
	var base: Control = level.touch_controls[0].get_node("Base")
	var rest: Vector2 = base.get_global_rect().get_center()
	touch_at(Vector2(400, 400), true)
	drag_to(Vector2(480, 400))
	get_tree().paused = true
	check(moving("ui_right"), false, "moving while paused")
	check(base.get_global_rect().get_center(), rest, "pad while paused")
	get_tree().paused = false
	level.get_node("CanvasLayer").hide()
	touch_at(Vector2(400, 400), true)
	check(base.get_global_rect().get_center(), rest, "pad on the game over screen")
	touch_at(Vector2(400, 400), false)

#--- Menu ---

func test_menu_intro_plays_once() -> void:
	var scene: PackedScene = load("res://Levels/main_menu.tscn")
	Global.intro_played = false
	var music: AudioStreamPlayer = Global.music()
	check(music.autoplay, false, "music before the menu")
	music.stop()
	var menu: Control = scene.instantiate()
	add_child(menu)
	var bg: Node2D = menu.get_node("bg")
	var button: Control = menu.get_node("Button")
	check(bg.to_global(menu.SWORD), Vector2(640, 360), "place of the sword at the start")
	check(button.modulate.a, 0.0, "menu at the start")
	await frames(40)
	check(menu.sword.get_node("sword").position != menu.sword.place, true, "sword in the air")
	check(bg.scale, Vector2(20, 20), "no zoom while the sword flies")
	await frames(40)
	check(menu.sword.get_node("sword").position, menu.sword.place, "sword in the hill")
	check(bg.scale, Vector2(20, 20), "no zoom while it wobbles")
	check(menu.sword.get_node("dirt").speeds.size() > 0, true, "dirt in the air")
	check(menu.get_node("sword_land").playing, true, "landing sound")
	check(music.playing, false, "music before the zoom")
	await frames(240)
	check(menu.sword, null, "thrown sword after the intro")
	check(bg.position, Vector2(640, 360), "background after the intro")
	check(bg.scale, Vector2(4, 4), "background size after the intro")
	check(button.modulate.a, 1.0, "menu after the intro")
	check(music.playing and music.stream == Global.MENU_MUSIC, true, "music after the zoom")
	menu.free()
	music.stop()
	Global.intro_played = false
	menu = scene.instantiate()
	add_child(menu)
	await frames(30)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(640, 320) #on the play button
	click.pressed = true
	get_viewport().push_input(click, true)
	check(menu.get_node("Button").modulate.a, 1.0, "menu after skipping")
	check(music.playing, true, "music after skipping")
	check(menu.get_node("bg").scale, Vector2(4, 4), "background size after skipping")
	check(menu.get_node("button delay").is_stopped(), true, "play button left alone")
	menu.free()
	menu = scene.instantiate()
	add_child(menu)
	check(menu.get_node("Button").modulate.a, 1.0, "menu when coming back")
	menu.free()

func test_runs_have_their_own_music() -> void:
	var music: AudioStreamPlayer = Global.music()
	check(music.stream, Global.RUN_MUSIC, "music of the run")
	check(music.playing, true, "playing")
	for song: AudioStream in [Global.MENU_MUSIC, Global.RUN_MUSIC]:
		check(song.loop, true, "repeats without a gap")
	check(music.bus, &"Music", "volume setting")
	music.pitch_scale = 0.6
	Global.play_music(Global.MENU_MUSIC)
	check(music.stream, Global.MENU_MUSIC, "music of the menu")
	check(music.volume_db < -40, true, "starts softly")
	await frames(75)
	check(music.volume_db > -12 and music.volume_db < -2, true, "getting louder")
	await frames(100)
	check_near(music.volume_db, 0.0, 0.01, "full volume")
	Global.play_music(Global.MENU_MUSIC)
	await frames(5)
	check(music.pitch_scale, 1.0, "speed after dying")
	Global.play_music(Global.RUN_MUSIC)
	await frames(5)
	check_near(music.volume_db, 0.0, 0.01, "the run starts at full volume")

func test_opening_scene() -> void:
	var scene: OpeningScene = level.get_node("opening_scene")
	var hero: Hero = player.hero
	var usual: Vector2 = hero.scale
	check(scene.playing, false, "scene after a retry")
	scene.play()
	check(get_tree().paused, true, "game waits")
	check(level.get_node("CanvasLayer").visible, false, "bars during the scene")
	check(hero.grip.visible, false, "sword in the door")
	check(hero.modulate.a, 0.0, "seen in the door")
	#keys do nothing until it is over
	await frames(10)
	for code: Key in [KEY_SPACE, KEY_ESCAPE]:
		for pressed: bool in [true, false]:
			var key: InputEventKey = InputEventKey.new()
			key.keycode = code
			key.physical_keycode = code
			key.pressed = pressed
			Input.parse_input_event(key)
			await frames(5)
	check(scene.playing, true, "goes on after a key")
	check(get_tree().paused, true, "game waits after a key")
	var waited: int = 0
	while scene.playing and waited < 400:
		await frames(1)
		waited += 1
	check(scene.playing, false, "still playing")
	check(get_tree().paused, false, "still paused")
	check(player.position.distance_to(OpeningScene.PLACE) < 5, true, "at the foot of the stairs")
	check(hero.scale.is_equal_approx(usual) and hero.modulate == Color.WHITE and hero.grip.visible, true, "looks as usual")
	check(level.get_node("CanvasLayer").visible, true, "bars afterwards")
	check(level.get_node("CanvasLayer/pause_menu").visible, false, "pause menu afterwards")
	check(scene.view.is_current(), true, "usual camera")
	await frames(3)
	check(player.attack_wait <= 0, true, "the key was no attack")
	Input.action_press("ui_down")
	await frames(30)
	check(player.position.y > OpeningScene.PLACE.y + 30, true, "can walk away from the stairs")

func test_opening_only_from_the_menu() -> void:
	Global.opening = true
	level.free()
	level = LEVEL.instantiate()
	add_child(level)
	player = level.get_node("ysort/Player")
	check(level.get_node("opening_scene").playing, true, "scene from the menu")
	check(Global.opening, false, "scene of the next run")

func test_info_page() -> void:
	Global.first_run = true
	Global.before_run = true
	var info: Control = load("res://Levels/info.tscn").instantiate()
	add_child(info)
	player.set_physics_process(false) #the level behind the page
	player.set_process(false)
	Global.energy = 50
	for i in info.tabs.size():
		check(info.page, i, "page")
		check(info.tabs[i].button_pressed, true, "tab selected")
		await frames(200) #long enough to play every snippet
		if i < info.tabs.size() - 1:
			info._on_next_pressed()
	check(Global.energy, 50, "energy, the snippets don't use or give any")
	check(info.get_node("next/label").text, "PLAY", "last button before the first run")
	info.play()
	info.get_node("button_delay").stop()
	info.free()
	check(Global.first_run, false, "first run after the page")
	Global.first_run = true
	Global.load_high_score()
	check(Global.first_run, false, "first run after starting the game again")
	Global.before_run = false
	info = load("res://Levels/info.tscn").instantiate()
	add_child(info)
	check(info.get_node("skip").visible, false, "skip button from the menu")
	info.open(info.tabs.size() - 1)
	check(info.get_node("next/label").text, "DONE", "last button from the menu")
	info.free()

func test_info_page_from_the_pause_menu() -> void:
	Global.before_run = true #stays so during the first run
	var menu: Control = level.get_node("CanvasLayer/pause_menu")
	level._on_pause_pressed()
	menu._on_info_pressed()
	var info: Control = level.get_node("CanvasLayer").get_children()[-1]
	check(menu.visible, false, "pause menu behind the page")
	check(info.get_node("skip").visible, false, "skip button")
	info.open(info.tabs.size() - 1)
	check(info.get_node("next/label").text, "DONE", "last button")
	await frames(30)
	var key: InputEventAction = InputEventAction.new()
	key.action = "pause.unpause"
	key.pressed = true
	Input.parse_input_event(key)
	await frames(2)
	Input.action_release("pause.unpause")
	await frames(30)
	check(is_instance_valid(info), false, "page after the pause key")
	check(menu.visible, true, "pause menu again")
	check(get_tree().paused, true, "still paused")
	Global.before_run = false

func test_info_hero_stats_fit_on_one_line() -> void:
	var info: Control = load("res://Levels/info.tscn").instantiate()
	add_child(info)
	info.open(1)
	await frames(3)
	for label: Label in info.get_node("page").get_children().filter(func(node: Node) -> bool: return node is Label):
		check(label.get_line_count(), 1, "lines of '%s'" % label.text)
	info.free()

func test_info_fits_the_page() -> void:
	#there is no window here, so the fonts would be made for a tiny one and measured wrong
	TextServerManager.get_primary_interface().font_set_global_oversampling(1)
	for mobile: bool in [false, true]:
		Global.mobile = mobile
		var info: Control = load("res://Levels/info.tscn").instantiate()
		add_child(info)
		for i in info.tabs.size():
			info.open(i)
			await frames(3)
			for label: Label in info.get_node("page").find_children("*", "Label", true, false):
				var height: float = label.get_line_count() * (label.get_line_height() + label.get_theme_constant("line_spacing"))
				var top: float = label.global_position.y
				if label.vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
					top += (label.size.y - height) / 2
				check(top + height < 612, true, "room for '%s'" % label.text)
		info.free()
	Global.mobile = false

#--- Mobile ---

func test_controls_fit_the_platform() -> void:
	var places: Dictionary = {
		"res://Levels/main_menu.tscn": ["Button3"],
		"res://Levels/settings.tscn": ["full_screen", "ColorRect2", "Control/move_keys", "Control2", "Control3", "sprint_key", "sprint", "cleave_key", "cleave"],
		"res://Levels/loading_menu.tscn": ["Control", "Control2", "Control3", "sprint_key", "sprint", "cleave_key", "cleave"],
		"res://Levels/level.tscn": ["CanvasLayer/pause_menu/controls", "CanvasLayer/pause_menu/enable_touch"]}
	var touch_controls: Dictionary = {"res://Levels/settings.tscn": "touch_controls", "res://Levels/loading_menu.tscn": "touch_controls",
		"res://Levels/level.tscn": "CanvasLayer/pause_menu/touch_controls"}
	for mobile: bool in [true, false]:
		Global.mobile = mobile
		for path: String in places:
			var scene: Node = load(path).instantiate()
			add_child(scene)
			for part: String in places[path]:
				check(scene.get_node(part).visible, not mobile, "%s in %s, mobile %s" % [part, path, mobile])
			if path in touch_controls:
				check(scene.get_node(touch_controls[path]).visible, mobile, "touch controls in %s, mobile %s" % [path, mobile])
			scene.queue_free()
			await get_tree().process_frame
	Global.mobile = false
