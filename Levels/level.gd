extends Node

const ENEMY = preload("res://Enemy/enemy1.tscn")
const MINI_BOSS = preload("res://Enemy/mini_boss.tscn")
const ARCHER = preload("res://Enemy/archer.tscn")
#most enemies alive at the same time
const MAX_ARCHERS = 5 #so arrows stay dodgeable
const MAX_SOLDIERS = 40
const MAX_BOSSES = 6
const PWRUP = preload("res://Levels/powerups.tscn")
const JOYSTICK = preload("res://joystick/virtual_joystick.tscn")
const ATT_JOYSTICK = preload("res://joystick/attack_joystick.tscn")
const SOLDIER_TIMERS = ["enemy_spawn_1", "enemy_spawn_2", "enemy_spawn_3", "enemy_spawn_4", "enemy_spawn_5", "enemy_spawn_6"]
const BOSS_TIMERS = ["mini_boss_spawn", "mini_boss_spawn2", "mini_boss_spawn3"]
#Each tier starts at its score. soldiers, bosses and archers are the seconds between two spawns
#per timer, 0 = not used yet. From the third tier on soldiers survive one normal hit,
#but not one with DAMAGE UP (+20)
const TIERS = [
	{"score": 0, "text": "", "color": Color.WHITE,
		"damage": 15, "soldier_health": 15, "boss_health": 150, "boss_damage": 15,
		"soldiers": [10, 10, 10, 0, 0, 0], "bosses": [60, 0, 0], "archers": 10},
	{"score": 150, "text": "DIFFICULTY+", "color": Color(1, 0.8, 0.38),
		"damage": 15, "soldier_health": 15, "boss_health": 180, "boss_damage": 15,
		"soldiers": [8, 8, 8, 10, 0, 0], "bosses": [45, 0, 0], "archers": 8},
	{"score": 250, "text": "DIFFICULTY++\nBASE DAMAGE+", "color": Color(0.98, 0.62, 0.25),
		"damage": 20, "soldier_health": 35, "boss_health": 220, "boss_damage": 17,
		"soldiers": [6, 6, 6, 8, 10, 0], "bosses": [40, 0, 0], "archers": 6},
	{"score": 400, "text": "DIFFICULTY+++\nBASE DAMAGE++", "color": Color(0.93, 0.4, 0.27),
		"damage": 30, "soldier_health": 45, "boss_health": 270, "boss_damage": 20,
		"soldiers": [6, 6, 6, 6, 8, 10], "bosses": [20, 55, 0], "archers": 5},
	{"score": 700, "text": "DIFFICULTY++++\nBASE DAMAGE+++", "color": Color(0.97, 0.3, 0.3),
		"damage": 40, "soldier_health": 60, "boss_health": 330, "boss_damage": 23,
		"soldiers": [4, 4, 4, 6, 6, 8], "bosses": [20, 30, 45], "archers": 4},
]
const ENDLESS_STEP = 300 #points per endless level, after the last tier
const ENDLESS_SPAWN = 0.92 #times the spawn time, per endless level
#shortest seconds between two spawns of one timer
const MIN_SOLDIER_TIME = 2.0
const MIN_BOSS_TIME = 12.0
const MIN_ARCHER_TIME = 2.5
var diff = -1 #current entry of TIERS
var endless_level = 0
#for the enemies that spawn next
var soldier_health = 15
var boss_health = 150
var boss_damage = 15
const GAME_OVER = preload("res://Levels/game_over.tscn")
const SLOW = 0.3 #speed of the game while the player dies
const SHADE = preload("res://Levels/death_shade.gd")
var dying = false
var touch = Global.touch_mode#Global.touch_mode #true = touch input mode is on
var joystick
var attack_joy

func _ready():
	$CanvasLayer/pause_menu/enable_touch/Touch.button_pressed = touch
	$game_loaded.play()
	$ysort/campfire.play()
	$ysort/campfire2.play()
	$ysort/flags/flag0.playAn(1)
	$ysort/flags/flag1.playAn(2)
	$ysort/flags/flag2.playAn(3)
	$ysort/flags/flag3.playAn(4)
	$CanvasLayer/pause_menu/volume.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Master"))
	$CanvasLayer/pause_menu/volume2.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Sfx"))
	$CanvasLayer/pause_menu/volume3.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	
	
func _process(_delta):
	if dying:
		return
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), $CanvasLayer/pause_menu/volume.value)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sfx"), $CanvasLayer/pause_menu/volume2.value)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), $CanvasLayer/pause_menu/volume3.value)
	$CanvasLayer/score_texture/score.text = ": " + str(Global.score)
	$CanvasLayer/health_bar/Label.text = str(Global.health) + "%"
	$CanvasLayer/energy_bar/Label2.text = str(Global.energy) + "%"
	if Input.is_action_just_pressed("pause.unpause"):
		_on_pause_pressed()
		$CanvasLayer/pause/delay.start()
	$CanvasLayer/energy_bar.value = Global.energy
	$CanvasLayer/health_bar.value = Global.health
	if Global.health <= 0:
		die()
		return
	if Global.on_powerup:
			if Global.powerupid() == 0:
				$CanvasLayer/poweruplabel1.text = "DAMAGE UP!"
				$CanvasLayer/poweruplabel2.text = ""
			elif Global.powerupid() == 3:
				$CanvasLayer/poweruplabel1.text = ""
				$CanvasLayer/poweruplabel2.text = "SPEED UP!"
			elif Global.powerupid() == 99:
				$CanvasLayer/poweruplabel1.text = "DAMAGE UP!"
				$CanvasLayer/poweruplabel2.text = "SPEED UP!"			
	else:
			$CanvasLayer/poweruplabel1.text = ""
			$CanvasLayer/poweruplabel2.text = ""
	if attack_joy and attack_joy.is_pressed:
		Input.action_press("attack")
	else:
		Input.action_release("attack")
		
	difficulty()

#the game slows down and gets dark around the player, then the game over screen appears over it
func die():
	dying = true
	Input.action_release("attack")
	$CanvasLayer.hide()
	$ysort/Player.die()
	for timer in SOLDIER_TIMERS + BOSS_TIMERS + ["archer_spawn"]:
		get_node(timer).stop()
	step_back()
	Engine.time_scale = SLOW
	var layer = CanvasLayer.new()
	layer.layer = 3
	add_child(layer)
	var shade = SHADE.new()
	shade.player = $ysort/Player
	layer.add_child(shade)
	var camera = $ysort/Player/Camera2D
	var music = Global.getAudio()
	var tween = create_tween().set_parallel().set_speed_scale(1 / SLOW) #in real seconds
	tween.tween_property(shade, "amount", 1.0, 1.8)
	tween.tween_property(camera, "zoom", Vector2(1.7, 1.7), 1.8).set_trans(Tween.TRANS_SINE)
	tween.tween_property(camera, "offset", Vector2(0, -115), 1.8).set_trans(Tween.TRANS_SINE) #leaves room for the text above him
	tween.tween_property(music, "pitch_scale", 0.6, 1.8)
	await tween.finished
	layer.add_child(GAME_OVER.instantiate())

#the enemies stop fighting and make room, so that the fallen player can be seen
func step_back():
	var player = $ysort/Player
	for enemy in $ysort.get_children():
		if enemy == player or not enemy.has_method("take_damage") or enemy.dead:
			continue
		if "swing" in enemy:
			enemy.swing.stop()
			enemy.swing.set_physics_process(false)
		enemy.set_physics_process(false)
		enemy.set_process(false)
		var sprite = enemy.get_node("AnimatedSprite2D")
		var away = enemy.position - player.position
		if absf(away.x) < 40: #to the sides, he lies in the middle
			away.x = 40.0 if away.x >= 0 else -40.0
		away.y *= 0.5
		var walk = create_tween()
		if away.length() < 130:
			walk.tween_property(enemy, "position", player.position + away.normalized() * randf_range(125, 150), 0.5).set_ease(Tween.EASE_OUT)
		else:
			walk.tween_interval(0.2)
		if String(sprite.animation).begins_with("windup") or String(sprite.animation).begins_with("attack"):
			sprite.play("walk_side")
			sprite.flip_h = away.x < 0 #looks at him, the art faces left
		walk.tween_callback(sprite.pause)

func createJoystick():
	for x in InputMap.action_get_events("attack"):
		if x is InputEventMouseButton: 
			InputMap.action_erase_event("attack", x)
			
	joystick = JOYSTICK.instantiate()
	$CanvasLayer.add_child(joystick)
	var children = $CanvasLayer.get_children()
	var index = children.size()-1
	$CanvasLayer.move_child($CanvasLayer.get_child(index), 0)
	
	attack_joy = ATT_JOYSTICK.instantiate()
	$CanvasLayer.add_child(attack_joy)
	children = $CanvasLayer.get_children()
	index = children.size()-1
	$CanvasLayer.move_child($CanvasLayer.get_child(index), 0)  		
	

func removeJoystick():
	$CanvasLayer.get_child(0).visible = false
	$CanvasLayer.get_child(0).queue_free()
	$CanvasLayer.get_child(1).visible = false
	$CanvasLayer.get_child(1).queue_free()
	attack_joy = null #_process reads it every frame
	var a = InputEventMouseButton.new()
	a.button_index = 1
	InputMap.action_add_event("attack",	a)
	
	
func spawn_soldier(marker):
	if get_tree().get_nodes_in_group("soldiers").size() >= MAX_SOLDIERS:
		return
	var enemy = ENEMY.instantiate()
	enemy.health = soldier_health
	enemy.kill_energy = kill_energy()
	enemy.add_to_group("soldiers")
	spawn(enemy, marker)

func spawn_boss(marker):
	if get_tree().get_nodes_in_group("bosses").size() >= MAX_BOSSES:
		return
	var miniboss = MINI_BOSS.instantiate()
	miniboss.health = boss_health
	miniboss.damage = boss_damage
	miniboss.add_to_group("bosses")
	spawn(miniboss, marker)

func spawn(enemy, marker):
	enemy.position = marker.position
	enemy.y_sort_enabled = true
	$ysort.add_child(enemy)

#enemies that need more than one hit give back more of the energy
func kill_energy():
	return 6 if soldier_health > Global.STARTING_DMG else 2

func _on_enemy_spawn_1_timeout():
	spawn_soldier($StartPositions/Marker2D)

func _on_enemy_spawn_2_timeout():
	spawn_soldier($StartPositions/Marker2D2)

func _on_enemy_spawn_3_timeout():
	spawn_soldier($StartPositions/Marker2D3)

func _on_enemy_spawn_4_timeout():
	spawn_soldier($StartPositions/Marker2D4)

func _on_enemy_spawn_5_timeout():
	spawn_soldier($StartPositions/Marker2D5)

func _on_enemy_spawn_6_timeout():
	spawn_soldier($StartPositions/Marker2D6)

func _on_archer_spawn_timeout():
	if get_tree().get_nodes_in_group("archers").size() >= MAX_ARCHERS:
		return
	spawn(ARCHER.instantiate(), $StartPositions.get_children().pick_random())

func _on_mini_boss_spawn_timeout():
	spawn_boss($StartPositions/Marker2D2)

func _on_mini_boss_spawn_2_timeout():
	spawn_boss($StartPositions/Marker2D4)

func _on_mini_boss_spawn_3_timeout():
	spawn_boss($StartPositions/Marker2D6)

func _on_powerup_timer_timeout():
	randomize()
	var pwrup = PWRUP.instantiate()
	var index = randi_range(1,3)
	var startpos = "powerup_locations/powerup_loc_" + str(index)
	pwrup.position = get_node(startpos).position
	$ysort.add_child(pwrup)

func _on_pause_pressed():
	$CanvasLayer/pause_menu/resume_button.disabled = false
	$CanvasLayer/pause_menu.show()
	$CanvasLayer/pause.hide()
	get_tree().paused = true
	
func _on_resume_button_pressed():
	$CanvasLayer/pause_menu/resume_button.disabled = true
	$CanvasLayer/pause_menu.hide()
	$CanvasLayer/pause.show()
	get_tree().paused = false

func _on_quit_button_pressed():
	Global.submit_score()
	Global.restartMusic()
	Global.reset()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Levels/main_menu.tscn")

#moves on to the next tier, or the next endless level, once the score is high enough
func difficulty():
	while diff + 1 < TIERS.size() and Global.score >= TIERS[diff + 1].score:
		diff += 1
		apply_tier(TIERS[diff])
	if diff == TIERS.size() - 1:
		var level = (Global.score - TIERS[diff].score) / ENDLESS_STEP
		if level > endless_level:
			endless_level = level
			apply_endless()

func apply_tier(tier):
	soldier_health = tier.soldier_health
	boss_health = tier.boss_health
	boss_damage = tier.boss_damage
	#keep the bonus of a running DAMAGE UP
	Global.damage += tier.damage - Global.STARTING_DMG
	Global.STARTING_DMG = tier.damage
	set_spawn_times(tier, 1.0)
	if tier.text != "":
		announce(tier.text, tier.color)

#from here on the last tier gets harder with every level. The base damage stays the same
func apply_endless():
	var tier = TIERS[-1]
	soldier_health = tier.soldier_health + 5 * endless_level
	boss_health = tier.boss_health + 30 * endless_level
	boss_damage = tier.boss_damage + endless_level
	set_spawn_times(tier, pow(ENDLESS_SPAWN, endless_level))
	announce("ENDLESS LEVEL " + str(endless_level), tier.color)

#a running timer keeps its countdown and uses the new time from the next spawn on
func set_spawn_times(tier, factor):
	for i in SOLDIER_TIMERS.size():
		set_spawn_time(SOLDIER_TIMERS[i], tier.soldiers[i], factor, MIN_SOLDIER_TIME)
	for i in BOSS_TIMERS.size():
		set_spawn_time(BOSS_TIMERS[i], tier.bosses[i], factor, MIN_BOSS_TIME)
	set_spawn_time("archer_spawn", tier.archers, factor, MIN_ARCHER_TIME)

func set_spawn_time(timer, seconds, factor, shortest):
	if seconds == 0: #not used in this tier
		return
	get_node(timer).wait_time = maxf(seconds * factor, shortest)
	if get_node(timer).is_stopped():
		get_node(timer).start()

func announce(text, color):
	$CanvasLayer/level_announce.text = text
	$CanvasLayer/level_announce.visible = true
	$CanvasLayer/announce_timer.start()
	$CanvasLayer/level_announce.add_theme_color_override("font_color", color)

func _on_announce_timer_timeout():
	$CanvasLayer/level_announce.visible = false

func _on_touch_toggled(button_pressed):
	Global.touch_mode = button_pressed #keep the choice for the next run
	if button_pressed:
		createJoystick()
	else:
		removeJoystick()
