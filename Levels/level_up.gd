extends Control
#Stops the game at every endless level, and the player chooses one of three upgrades.
#With a click or tap, the keys 1 to 3, or left and right and then enter

const FONT = preload("res://assets/fonts/04B_30__.TTF")
const CARDS = 3
const CARD = Vector2(320, 360)
const GAP = 30.0
const TOP = 215.0
const PICTURE = 110.0
const WAIT = 0.5 #seconds before a choice counts, so that nobody picks one by accident while fighting
const CREAM = Color(1, 0.94, 0.84)
const GOLD = Color(1, 0.8, 0.38)
const DARK = Color(0.11, 0.05, 0.16)

var waiting: int = 0 #level ups that are still to come
var last_level: int = 0
var ids: Array = []
var open_time: float = 0.0
@onready var cards: Control = $cards

func _ready() -> void:
	process_mode = PROCESS_MODE_WHEN_PAUSED
	hide()
	visibility_changed.connect(hide_message)

#the message about the map would show through behind the title. It goes on after the choice
func hide_message() -> void:
	get_node("../event_announce").modulate.a = 0.0 if visible else 1.0

#one choice for each level, also if several were reached at once
func start_endless(level: int) -> void:
	waiting += level - last_level
	last_level = level
	if not visible:
		open.call_deferred()

func open() -> void:
	if waiting <= 0 or Global.health <= 0:
		return
	waiting -= 1
	ids = Upgrades.pick(CARDS)
	open_time = 0.0
	Global.music().process_mode = PROCESS_MODE_ALWAYS #goes on, unlike in the pause menu
	get_tree().paused = true
	for card in cards.get_children():
		card.free()
	var width: float = ids.size() * (CARD.x + GAP) - GAP
	for i in ids.size():
		add_card(i, Vector2((1280 - width) / 2 + i * (CARD.x + GAP), TOP))
	cards.modulate.a = 0
	show()
	$sound.play()

func _process(delta: float) -> void:
	if visible:
		open_time += delta
		cards.modulate.a = minf(open_time / WAIT, 1)

func _input(event: InputEvent) -> void:
	if not visible or event.is_echo():
		return
	if event is InputEventKey and event.pressed:
		var number: int = event.physical_keycode - KEY_1
		if number >= 0 and number < ids.size():
			choose(number)
	#nothing is selected at first, or space would choose right away in the middle of a fight
	if (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")) and get_viewport().gui_get_focus_owner() == null:
		cards.get_child(0).grab_focus()
		get_viewport().set_input_as_handled()

func choose(index: int) -> void:
	if not visible or open_time < WAIT:
		return
	Upgrades.take(ids[index])
	hide()
	get_tree().paused = false
	Global.music().process_mode = PROCESS_MODE_INHERIT
	if waiting > 0:
		open()

func add_card(index: int, place: Vector2) -> void:
	var id: String = ids[index]
	var about: Dictionary = Upgrades.LIST[id]
	var card: Button = Button.new()
	card.position = place
	card.size = CARD
	for state: String in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(state, frame(state != "normal"))
	card.pressed.connect(choose.bind(index))
	cards.add_child(card)
	if about.icon != "":
		var picture: TextureRect = TextureRect.new()
		picture.texture = load(Upgrades.ICONS % about.icon)
		picture.modulate = about.get("tint", Color.WHITE)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.position = Vector2((CARD.x - PICTURE) / 2, 28)
		picture.size = Vector2(PICTURE, PICTURE)
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		card.add_child(picture)
	else:
		var picture: Control = Control.new()
		picture.position = Vector2((CARD.x - PICTURE) / 2, 28)
		picture.mouse_filter = MOUSE_FILTER_IGNORE
		picture.draw.connect(draw_skill.bind(picture, about.skill))
		card.add_child(picture)
	var facts: Array = Upgrades.describe(id)
	add_text(card, about.title, 155, 40, 32, GOLD)
	add_text(card, facts[0], 200, 60, 19, CREAM)
	add_text(card, "%s > %s" % [facts[1], facts[2]] if facts.size() > 2 else facts[1], 270, 50, 32, CREAM)

func draw_skill(picture: Control, skill: String) -> void:
	SkillIcon.draw_pixels(picture, SkillIcon.PIXELS[skill], Vector2(PICTURE, PICTURE), PICTURE / 10, SkillIcon.COLORS[skill])

func add_text(card: Control, words: String, top: float, height: float, font_size: int, color: Color) -> void:
	var label: Label = Label.new()
	label.position = Vector2(14, top)
	label.size = Vector2(CARD.x - 28, height)
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", DARK)
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.text = words
	card.add_child(label)

func frame(selected: bool) -> StyleBoxFlat:
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = Color(0.32, 0.17, 0.36) if selected else Color(0.2, 0.11, 0.27)
	box.border_color = GOLD if selected else Color(0.557, 0.329, 0.227)
	box.set_border_width_all(5)
	box.anti_aliasing = false
	return box
