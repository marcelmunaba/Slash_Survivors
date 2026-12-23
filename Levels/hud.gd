extends CanvasLayer
#The bars, score and messages over the level. Only updates when a number changes

const BAR_MIDDLE = Vector2(160, 156.5) #in the pictures of the bars
const ENERGY_SPEED = 40.0 #per second, how fast the bar follows when a lot changes at once

var shown_energy: float = Global.energy
@onready var heart_size: Vector2 = $heart.scale
@onready var heart_place: Vector2 = $heart.position

func _ready() -> void:
	Global.stats_changed.connect(update_stats)
	Global.healed.connect(show_healing)
	update_stats()

func update_stats() -> void:
	$score_texture/score.text = ": " + str(Global.score)
	#percent only makes sense while the bar goes up to 100
	$health_bar/Label.text = str(Global.health) + ("%" if Global.max_health == 100 else "/" + str(Global.max_health))
	center($health_bar/Label)
	$health_bar.max_value = Global.max_health
	$health_bar.value = Global.health
	set_process(true)

func show_healing(before: int) -> void:
	var effect: HealEffect = HealEffect.new(before, Global.health)
	$heart.add_sibling(effect)
	var beat: Tween = create_tween()
	beat.tween_method(beat_heart, 1.0, 1.3, 0.1)
	beat.tween_method(beat_heart, 1.3, 1.0, 0.3)

#bigger around its middle
func beat_heart(times: float) -> void:
	$heart.scale = heart_size * times
	$heart.position = heart_place - $heart.size * heart_size * (times - 1) / 2

#counts to the new energy instead of jumping there
func _process(delta: float) -> void:
	shown_energy = move_toward(shown_energy, Global.energy, ENERGY_SPEED * delta)
	$energy_bar/Label2.text = str(roundi(shown_energy)) + "%"
	center($energy_bar/Label2)
	$energy_bar.value = shown_energy
	if shown_energy == Global.energy:
		set_process(false)

#in the middle of its bar, however long the text is
func center(label: Label) -> void:
	label.reset_size()
	label.position = BAR_MIDDLE - label.size * label.scale / 2

#a big message that disappears by itself
func announce(text: String, color: Color) -> void:
	$level_announce.text = text
	$level_announce.add_theme_color_override("font_color", color)
	$level_announce.visible = true
	$announce_timer.start()

#what happens on the map, at the top so that both messages can be read
func announce_event(text: String) -> void:
	$event_announce.text = text
	$event_announce.visible = true
	$event_timer.start()

func _on_announce_timer_timeout() -> void:
	$level_announce.visible = false

func _on_event_timer_timeout() -> void:
	$event_announce.visible = false
