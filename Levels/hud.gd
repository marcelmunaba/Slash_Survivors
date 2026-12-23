extends CanvasLayer
#The bars, score and messages over the level. Only updates when a number changes

const BAR_MIDDLE = Vector2(160, 156.5) #in the pictures of the bars
const ENERGY_SPEED = 40.0 #per second, how fast the bar follows when a lot changes at once

var shown_energy: float = Global.energy
var event_shown: bool = false #the warning of an event can be read
var next_change: String = ""

func _ready() -> void:
	Global.stats_changed.connect(update_stats)
	update_stats()

func update_stats() -> void:
	$score_texture/score.text = ": " + str(Global.score)
	#percent only makes sense while the bar goes up to 100
	$health_bar/Label.text = str(Global.health) + ("%" if Global.max_health == 100 else "/" + str(Global.max_health))
	center($health_bar/Label)
	$health_bar.max_value = Global.max_health
	$health_bar.value = Global.health
	set_process(true)
	$poweruplabel1.text = "DAMAGE UP!" if Global.damage_boosted() else ""
	$poweruplabel2.text = "SPEED UP!" if Global.speed_boosted() else ""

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
	event_shown = true
	show_event(text)

#a change of the map can wait until the warning of an event was read
func announce_change(text: String) -> void:
	if event_shown:
		next_change = text
	else:
		show_event(text)

func show_event(text: String) -> void:
	$event_announce.text = text
	$event_announce.visible = true
	$event_timer.start()

func _on_announce_timer_timeout() -> void:
	$level_announce.visible = false

func _on_event_timer_timeout() -> void:
	$event_announce.visible = false
	event_shown = false
	if next_change != "":
		show_event(next_change)
		next_change = ""
