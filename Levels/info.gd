extends Control
#The information page: how to play, the hero, the enemies, the powerups, the waves and the events.
#Opened from the main menu, from the pause menu, and once by itself before the first run.
#The numbers and pictures come from the game itself, so they stay right when the balance changes

const Spawner = preload("res://Levels/spawner.gd")
const Powerup = preload("res://Levels/powerups.gd")
const FONT = preload("res://assets/fonts/04B_30__.TTF")
const TOUCH_CONTROLS = preload("res://Levels/touch_controls.tscn")
const SUPPLY_CRATE = preload("res://Levels/supply_crate.tscn")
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

signal closed #only from the pause menu, otherwise the scene changes

var page: int = 0
var over_game: bool = false #opened from the pause menu, set before it is added
var next_scene: String = ""
var before_run: bool = false
@onready var tabs: Array[Node] = $tabs.get_children()
@onready var builders: Array[Callable] = [show_basics, show_hero, show_enemies, show_powerups, show_waves, show_events]

func _ready() -> void:
	before_run = Global.before_run and not over_game
	$bg.play("default")
	for i in tabs.size():
		tabs[i].pressed.connect(open.bind(i))
	$skip.visible = before_run
	if not before_run: #no need to show it again before the first run
		mark_as_seen()
	open(0)

func open(index: int) -> void:
	page = index
	for child in $page.get_children():
		child.queue_free()
	for i in tabs.size():
		tabs[i].button_pressed = i == page
	var last: bool = page == tabs.size() - 1
	$next/label.text = "NEXT" if not last else "PLAY" if before_run else "DONE"
	builders[page].call()

func _on_next_pressed() -> void:
	if page < tabs.size() - 1:
		$AudioStreamPlayer.play(0.1)
		open(page + 1)
	elif before_run:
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
	leave("res://Levels/mode_select.tscn" if before_run else "res://Levels/main_menu.tscn")

func _input(event: InputEvent) -> void:
	if over_game and event.is_action_pressed("pause.unpause"):
		_on_back_pressed()

#waits for the click sound
func leave(scene: String) -> void:
	next_scene = scene
	$AudioStreamPlayer.play(0.1)
	$button_delay.start()

func _on_button_delay_timeout() -> void:
	if over_game: #back to the pause menu
		closed.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file(next_scene)

#--- Pages ---

func show_basics() -> void:
	if Global.mobile:
		var controls: Control = TOUCH_CONTROLS.instantiate()
		controls.position = Vector2(-40, 15)
		$page.add_child(controls)
		var attack: Label = controls.get_node("attack/name")
		attack.text = "basic attack"
		attack.add_theme_font_size_override("font_size", 28)
	else:
		show_keys()
	var rules: Array = [
		["health_filled", "Stay above 0% health."],
		["energy", "Moves cost energy. +%d per second, more per kill." % Player.ENERGY_REGEN],
		["score", "More points, stronger enemies."],
		["speed", "Walk over powerups to use them."]]
	for i in rules.size():
		var top: float = 250 + i * 60
		icon($page, ICONS % rules[i][0], Rect2(40, top, 46, 46))
		text($page, rules[i][1], Rect2(110, top, WIDTH - 130, 46), 20, CREAM, HORIZONTAL_ALIGNMENT_LEFT)

func show_keys() -> void:
	var controls: Array = [["Move", "or arrow keys", ["W", "A", "S", "D"]], ["Basic attack", "or left click", ["Space"]],
		["Sprint", "hold", ["Shift"]], ["Cleave", "then click", ["Q"]],
		["Dash", "upgrade", ["E"]], ["Shockwave", "upgrade", ["R"]], ["Pause", "", ["Esc"]]]
	var places: Array = [0.0, 263.0, 508.0, 641.0, 779.0, 897.0, 1090.0]
	for i in controls.size():
		var keys: Array = controls[i][2]
		var width: float = [253.0, 235.0, 123.0, 128.0, 108.0, 183.0, 110.0][i]
		var box: Control = card(Rect2(places[i], 10, width, 205))
		for k in keys.size():
			icon(box, KEYS % keys[k], Rect2((width - keys.size() * 60) / 2 + k * 60 - 13, 18, 86, 86))
		text(box, controls[i][0], Rect2(0, 108, width, 40), 24, GOLD)
		text(box, controls[i][1], Rect2(0, 152, width, 36), 17, CREAM)

func show_hero() -> void:
	var stats: Array = [["Health", Global.MAX_HEALTH], ["Energy", Global.MAX_ENERGY], ["Base damage", Global.START_DAMAGE], ["Speed", Global.START_SPEED]]
	for i in stats.size():
		text($page, "%s %d" % stats[i], Rect2(i * WIDTH / 4, 5, WIDTH / 4, 40), 22, GOLD)
	var moves: Array = [
		["attack", "Basic attack", "%d energy\n\nHits everyone in front." % Player.ATTACK_COST],
		["sprint", "Sprint", "%d energy per second\n\n%sx speed" % [Player.SPRINT_COST, Player.SPRINT_BOOST]],
		["cleave", "Cleave", "%d energy\n%ds cooldown\n\n%dx damage in a cone\n%d%% lifesteal" % [
			Cleave.COST, Cleave.COOLDOWN, Cleave.DAMAGE_TIMES, roundi(Cleave.LIFESTEAL * 100)]],
		["dash", "Dash", "%d energy\n%ds cooldown\n\nInvulnerable during the dash.\nUpgrade only." % [Dash.COST, Dash.COOLDOWN]],
		["shockwave", "Shockwave", "%d energy\n%ds cooldown\n\nKnocks back and stuns surrounding enemies for %s seconds.\nUpgrade only." % [Shockwave.COST, Shockwave.COOLDOWN, Shockwave.STUN]]]
	for i in moves.size():
		var snippet: HeroSnippet = HeroSnippet.new()
		snippet.move = moves[i][0]
		var box: Control = snippet_card(i, moves.size(), 60, snippet, moves[i][1], moves[i][2])
		if moves[i][0] == "cleave":
			snippet.position.x = 55
		snippet.scale = Vector2.ONE * {"cleave": 0.62, "dash": 1.1, "shockwave": 0.9}.get(moves[i][0], 1.7)
		box.move_child(snippet.get_parent(), 0)

func show_enemies() -> void:
	var last: Dictionary = Spawner.TIERS[-1]
	var kinds: Array = [
		[Spawner.SOLDIER, "Soldier", last.soldier_health, 0, "Dodge when he lights up."],
		[Spawner.ARCHER, "Archer", 0, 0, "Dies in one hit."],
		[Spawner.MINI_BOSS, "Commander", last.boss_health, last.boss_damage, "Back off when his sword glows."]]
	var cards: int = kinds.size() + 1
	for i in kinds.size():
		var enemy: Enemy = kinds[i][0].instantiate()
		var stats: String = "Health %s\nDamage %s\nSpeed %d\nPoints %d\nEnergy +%d" % [
			growing(enemy.health, kinds[i][2]), growing(enemy.damage, kinds[i][3]), enemy.speed, enemy.points, enemy.kill_energy]
		var snippet: EnemySnippet = EnemySnippet.new(enemy)
		enemy.free()
		snippet_card(i, cards, 5, snippet, kinds[i][1], stats + "\n\n" + kinds[i][4])
		snippet.scale = Vector2.ONE * 1.45
	snippet_card(cards - 1, cards, 5, elites([Spawner.SOLDIER, Spawner.ARCHER], 45), "Elites",
		"Soldiers and archers\nSpeed %d\nFaster arrows\n\nCome in an ambush." % Enemy.ELITE_SPEED)

#walking next to each other, two times gap apart
func elites(scenes: Array, gap: float) -> Node2D:
	var group: Node2D = Node2D.new()
	for i in scenes.size():
		var enemy: Enemy = scenes[i].instantiate()
		enemy.become_elite()
		var snippet: EnemySnippet = EnemySnippet.new(enemy)
		snippet.steps = [["walk_side", -1, EnemySnippet.WALK_TIME]]
		enemy.free()
		snippet.position = Vector2((i * 2 - scenes.size() + 1) * gap, (i % 2) * 20 - 10)
		group.add_child(snippet)
	return group

#a number that gets higher during a run
func growing(first: int, last: int) -> String:
	return str(first) if last <= first else "%d to %d+" % [first, last]

func show_powerups() -> void:
	var powerup: Node = Spawner.POWERUP.instantiate()
	var time: int = powerup.get_node("buff_timer").wait_time
	powerup.free()
	var kinds: Array = [
		["Damage up", "+%d damage\nLonger reach\n\n%d seconds" % [Powerup.DAMAGE_BONUS, time]],
		["Energy", "%dx energy regain\n%dx faster cooldowns\n\n%d seconds" % [Powerup.ENERGY_RATE, Cleave.ENERGY_BOOST, time]],
		["Health", "+%d health\n\nInstant" % Powerup.HP_BONUS],
		["Speed up", "+%d speed\nFree sprint\n\n%d seconds" % [Powerup.SPEED_BONUS, time]]]
	for i in kinds.size():
		var snippet: PowerupIcon = take_icon()
		snippet_card(i, 4, 5, snippet, kinds[i][0], kinds[i][1])
		snippet.scale = Vector2.ONE * 0.12
		snippet.show_kind(Powerup.ICONS[i], Powerup.COLORS[i])

#the spinning picture out of a real powerup
func take_icon() -> PowerupIcon:
	var powerup: Node = Spawner.POWERUP.instantiate()
	var picture: PowerupIcon = powerup.get_node("icon")
	powerup.remove_child(picture)
	picture.owner = null
	powerup.free()
	return picture

func show_waves() -> void:
	var rows: Array = [["Points", "Base damage", "Soldier health", "Commander health", "Enemies / min"]]
	for tier: Dictionary in Spawner.TIERS:
		rows.append([tier.score, tier.damage, tier.soldier_health, tier.boss_health, per_minute(tier)])
	for y in rows.size():
		var row: Control = card(Rect2(0, 20 + y * 62, WIDTH, 54))
		row.color = SHADE if y == 0 else CARD
		for x in rows[y].size():
			text(row, str(rows[y][x]), Rect2(x * WIDTH / 5, 0, WIDTH / 5, 50), 17 if y == 0 else 24, GOLD if y == 0 or x == 0 else CREAM)
	text($page, "Then every %d points: stronger enemies and an upgrade." % Spawner.ENDLESS_STEP,
		Rect2(40, 415, WIDTH - 80, 70), 20, CREAM)

func show_events() -> void:
	var supplies: Node2D = Node2D.new()
	var crate: Node = SUPPLY_CRATE.instantiate()
	for part: String in ["glow", "picture"]:
		var picture: Node = crate.get_node(part)
		crate.remove_child(picture)
		picture.owner = null
		supplies.add_child(picture)
	crate.free()
	var arrows: ArrowSnippet = ArrowSnippet.new()
	arrows.scale = Vector2.ONE * 0.8 #four cards are narrow
	var events: Array = [
		[elites([Spawner.ARCHER, Spawner.SOLDIER, Spawner.SOLDIER], 38), "Ambush", "Elite soldiers and archers"],
		[arrows, "Arrow rain", "%d damage\n\nAvoid the red" % MapEvents.ARROW_DAMAGE],
		[supplies, "Supply drop", "Guarded by a knight\n\nTwo powerups\n\n%d seconds" % MapEvents.TIMES[MapEvents.Kind.SUPPLIES]],
		[upgrade_cards(), "Upgrade", "Pick 1 of 3\n\nEvery %d points after %d" % [
			Spawner.ENDLESS_STEP, Spawner.TIERS[-1].score]]]
	for i in events.size():
		snippet_card(i, events.size(), 5, events[i][0], events[i][1], events[i][2])

#three small cards like on the upgrade screen
func upgrade_cards() -> Node2D:
	var cards: Node2D = Node2D.new()
	var ids: Array = ["damage", "max_health", "energy"]
	for i in ids.size():
		var edge: ColorRect = ColorRect.new()
		edge.color = GOLD if i == 1 else Color(0.557, 0.329, 0.227)
		edge.position = Vector2(i * 80 - 115, -48)
		edge.size = Vector2(70, 96)
		cards.add_child(edge)
		var inside: ColorRect = ColorRect.new()
		inside.color = Color(0.2, 0.11, 0.27)
		inside.position = Vector2(4, 4)
		inside.size = edge.size - Vector2(8, 8)
		edge.add_child(inside)
		icon(edge, ICONS % Upgrades.LIST[ids[i]].icon, Rect2(12, 25, 46, 46))
	return cards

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
	text(box, title, Rect2(0, PICTURE + 12, width, 40), 28 if count < 5 else 22, GOLD)
	text(box, about, Rect2(12, PICTURE + 56, width - 24, 485 - top - PICTURE - 60), 19 if count < 5 else 17, CREAM).vertical_alignment = VERTICAL_ALIGNMENT_TOP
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
