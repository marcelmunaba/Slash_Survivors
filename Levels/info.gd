extends Control
#The information page: how to play, the hero, the enemies, the powerups and how the waves get harder.
#Opened from the main menu, and once by itself before the first run.
#The numbers and pictures come from the game itself, so they stay right when the balance changes

const Spawner = preload("res://Levels/spawner.gd")
const Powerup = preload("res://Levels/powerups.gd")
const FONT = preload("res://assets/fonts/04B_30__.TTF")
const TOUCH_CONTROLS = preload("res://Levels/touch_controls.tscn")
const KEYS = "res://assets/GUI/Keyboard & Mouse/Light/%s_Key_Light.png"
const ICONS = "res://assets/icons/%s.PNG"
const CREAM = Color(1, 0.94, 0.84)
const GOLD = Color(1, 0.8, 0.38)
const DARK = Color(0.11, 0.05, 0.16)
const CARD = Color(0.24, 0.14, 0.32, 0.75)
const SHADE = Color(0.07, 0.035, 0.11, 0.8) #behind the pictures
const WIDTH = 1200.0 #of a page
const GAP = 20.0
const PICTURE = 180.0 #height of the moving pictures

var page: int = 0
var next_scene: String = ""
@onready var tabs: Array[Node] = $tabs.get_children()
@onready var builders: Array[Callable] = [show_basics, show_hero, show_enemies, show_powerups, show_waves]

func _ready() -> void:
	$bg.play("default")
	for i in tabs.size():
		tabs[i].pressed.connect(open.bind(i))
	$skip.visible = Global.before_run
	if not Global.before_run: #no need to show it again before the first run
		mark_as_seen()
	open(0)

func open(index: int) -> void:
	page = index
	for child in $page.get_children():
		child.queue_free()
	for i in tabs.size():
		tabs[i].button_pressed = i == page
	var last: bool = page == tabs.size() - 1
	$next/label.text = "NEXT" if not last else "PLAY" if Global.before_run else "DONE"
	builders[page].call()

func _on_next_pressed() -> void:
	if page < tabs.size() - 1:
		$AudioStreamPlayer.play(0.1)
		open(page + 1)
	elif Global.before_run:
		play()
	else:
		leave("res://Levels/main_menu.tscn")

func mark_as_seen() -> void:
	if Global.first_run:
		Global.first_run = false
		Global.save()

func play() -> void:
	mark_as_seen()
	leave("res://Levels/loading_menu.tscn")

func _on_back_pressed() -> void:
	leave("res://Levels/mode_select.tscn" if Global.before_run else "res://Levels/main_menu.tscn")

#waits for the click sound
func leave(scene: String) -> void:
	next_scene = scene
	$AudioStreamPlayer.play(0.1)
	$button_delay.start()

func _on_button_delay_timeout() -> void:
	get_tree().change_scene_to_file(next_scene)

#--- Pages ---

func show_basics() -> void:
	if Global.mobile:
		var controls: Control = TOUCH_CONTROLS.instantiate()
		controls.position = Vector2(-40, 15)
		$page.add_child(controls)
	else:
		show_keys()
	var rules: Array = [
		["health_filled", "Enemies take your health. At 0% the run is over."],
		["energy", "Attacks, sprinting and the cleave use energy. You get %d back every %s seconds, and more for every kill." % [Player.ENERGY_REGEN, regen_time()]],
		["score", "Every kill gives points. The more points, the more and the stronger the enemies."],
		["speed", "Powerups appear on the map. Walk over them to use them."]]
	for i in rules.size():
		var top: float = 250 + i * 60
		icon($page, ICONS % rules[i][0], Rect2(40, top, 46, 46))
		text($page, rules[i][1], Rect2(110, top, WIDTH - 130, 46), 20, CREAM, HORIZONTAL_ALIGNMENT_LEFT)

func regen_time() -> String:
	var player: Node = HeroSnippet.PLAYER.instantiate()
	var time: float = player.get_node("hero/energy_timer").wait_time
	player.free()
	return str(time)

func show_keys() -> void:
	var controls: Array = [["Move", "or arrow keys", ["W", "A", "S", "D"]], ["Attack", "or left click", ["Space"]],
		["Sprint", "hold", ["Shift"]], ["Cleave", "then click", ["Q"]], ["Pause", "", ["Esc"]]]
	var places: Array = [0.0, 340.0, 560.0, 780.0, 1000.0]
	for i in controls.size():
		var keys: Array = controls[i][2]
		var width: float = 320.0 if keys.size() > 1 else 200.0
		var box: Control = card(Rect2(places[i], 10, width, 205))
		for k in keys.size():
			icon(box, KEYS % keys[k], Rect2((width - keys.size() * 74) / 2 + k * 74 - 6, 18, 86, 86))
		text(box, controls[i][0], Rect2(0, 108, width, 40), 28, GOLD)
		text(box, controls[i][1], Rect2(0, 152, width, 36), 18, CREAM)

func show_hero() -> void:
	var stats: Array = [["Health", Global.MAX_HEALTH], ["Energy", Global.MAX_ENERGY], ["Damage", Global.START_DAMAGE], ["Speed", Global.START_SPEED]]
	for i in stats.size():
		text($page, "%s %d" % stats[i], Rect2(i * WIDTH / 4, 5, WIDTH / 4, 40), 26, GOLD)
	var moves: Array = [
		["attack", "Attack", "%d energy\n\nHits everything in front of you, at most every %s seconds." % [Player.ATTACK_COST, Player.ATTACK_DELAY]],
		["sprint", "Sprint", "%d energy per second\n\n%s times your speed, to get away or to reach the archers." % [Player.SPRINT_COST, Player.SPRINT_BOOST]],
		["cleave", "Cleave", "%d energy, every %d seconds\n\n%d times your damage to everything in the cone. Heals %d%% of it." % [
			Cleave.COST, Cleave.COOLDOWN, Cleave.DAMAGE_TIMES, roundi(Cleave.LIFESTEAL * 100)]]]
	for i in moves.size():
		var snippet: HeroSnippet = HeroSnippet.new()
		snippet.move = moves[i][0]
		var box: Control = snippet_card(i, 3, 60, snippet, moves[i][1], moves[i][2])
		if moves[i][0] == "cleave":
			snippet.position.x = 90
		snippet.scale = Vector2.ONE * (0.85 if moves[i][0] == "cleave" else 1.7)
		box.move_child(snippet.get_parent(), 0)

func show_enemies() -> void:
	var last: Dictionary = Spawner.TIERS[-1]
	var kinds: Array = [
		[Spawner.SOLDIER, "Soldier", last.soldier_health, 0, "Strikes from close by. Step aside when he lights up."],
		[Spawner.ARCHER, "Archer", 0, 0, "Shoots from afar, so chase him. Any hit kills him."],
		[Spawner.MINI_BOSS, "Commander", last.boss_health, last.boss_damage, "Slow, but hits hard. Back off when his sword heats up."]]
	for i in kinds.size():
		var enemy: Enemy = kinds[i][0].instantiate()
		var stats: String = "Health %s\nDamage %s\nSpeed %d\nPoints %d, energy +%d" % [
			growing(enemy.health, kinds[i][2]), growing(enemy.damage, kinds[i][3]), enemy.speed, enemy.points, enemy.kill_energy]
		var snippet: EnemySnippet = EnemySnippet.new(enemy)
		enemy.free()
		snippet_card(i, 3, 5, snippet, kinds[i][1], stats + "\n\n" + kinds[i][4])
		snippet.scale = Vector2.ONE * 1.45

#a number that gets higher during a run
func growing(first: int, last: int) -> String:
	return str(first) if last <= first else "%d to %d+" % [first, last]

func show_powerups() -> void:
	var powerup: Node = Spawner.POWERUP.instantiate()
	var time: int = powerup.get_node("buff_timer").wait_time
	var frames: SpriteFrames = powerup.get_node("icon").sprite_frames
	powerup.free()
	var kinds: Array = [
		["Damage up", "+%d damage and a longer reach.\n\n%d seconds" % [Powerup.DAMAGE_BONUS, time]],
		["Energy", "Energy comes back %d times as fast.\n\n%d seconds" % [Powerup.ENERGY_RATE, time]],
		["Health", "+%d health.\n\nRight away" % Powerup.HP_BONUS],
		["Speed up", "+%d speed. You run without using energy.\n\n%d seconds" % [Powerup.SPEED_BONUS, time]]]
	for i in kinds.size():
		var snippet: Sprite2D = Sprite2D.new()
		snippet.texture = frames.get_frame_texture(Powerup.ICONS[i], 0)
		snippet_card(i, 4, 5, snippet, kinds[i][0], kinds[i][1])
		snippet.scale = Vector2.ONE * 0.13
		var bob: Tween = snippet.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
		bob.tween_property(snippet, "position:y", snippet.position.y - 8, 0.7)
		bob.tween_property(snippet, "position:y", snippet.position.y + 8, 0.7)

func show_waves() -> void:
	text($page, "Your points decide how hard it gets. You get stronger too.", Rect2(0, 5, WIDTH, 40), 22, CREAM)
	var rows: Array = [["Points", "Your damage", "Soldier health", "Commander health", "Enemies a minute"]]
	for tier: Dictionary in Spawner.TIERS:
		rows.append([tier.score, tier.damage, tier.soldier_health, tier.boss_health, per_minute(tier)])
	for y in rows.size():
		var row: Control = card(Rect2(0, 58 + y * 58, WIDTH, 50))
		row.color = SHADE if y == 0 else CARD
		for x in rows[y].size():
			text(row, str(rows[y][x]), Rect2(x * WIDTH / 5, 0, WIDTH / 5, 50), 17 if y == 0 else 24, GOLD if y == 0 or x == 0 else CREAM)
	text($page, "After that, every %d points start an endless level: the enemies come faster and get stronger, but you don't." % Spawner.ENDLESS_STEP,
		Rect2(40, 415, WIDTH - 80, 70), 20, CREAM)

func per_minute(tier: Dictionary) -> int:
	var count: float = 0.0
	for seconds: int in tier.soldiers + tier.bosses + [tier.archers]:
		if seconds > 0:
			count += 60.0 / seconds
	return roundi(count)

#--- Building blocks ---

func card(rect: Rect2) -> ColorRect:
	var box: ColorRect = ColorRect.new()
	box.color = CARD
	box.position = rect.position
	box.size = rect.size
	$page.add_child(box)
	return box

#one of several cards next to each other: a moving picture, a name and a text
func snippet_card(index: int, count: int, top: float, snippet: Node2D, title: String, about: String) -> Control:
	var width: float = (WIDTH - GAP * (count - 1)) / count
	var box: Control = card(Rect2(index * (width + GAP), top, width, 485 - top))
	var stage: ColorRect = ColorRect.new()
	stage.color = SHADE
	stage.position = Vector2(8, 8)
	stage.size = Vector2(width - 16, PICTURE)
	stage.clip_contents = true
	box.add_child(stage)
	snippet.position = stage.size / 2
	stage.add_child(snippet)
	text(box, title, Rect2(0, PICTURE + 12, width, 40), 28, GOLD)
	text(box, about, Rect2(12, PICTURE + 56, width - 24, 485 - top - PICTURE - 60), 19, CREAM).vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return box

func text(parent: Node, words: String, rect: Rect2, font_size: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var label: Label = Label.new()
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", DARK)
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.text = words
	parent.add_child(label)
	return label

func icon(parent: Node, path: String, rect: Rect2) -> void:
	var picture: TextureRect = TextureRect.new()
	picture.texture = load(path)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.position = rect.position
	picture.size = rect.size
	parent.add_child(picture)
