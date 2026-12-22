extends CanvasLayer
#The bars, score and messages over the level. Only updates when a number changes

func _ready() -> void:
	Global.stats_changed.connect(update_stats)
	update_stats()

func update_stats() -> void:
	$score_texture/score.text = ": " + str(Global.score)
	$health_bar/Label.text = str(Global.health) + "%"
	$health_bar.value = Global.health
	$energy_bar/Label2.text = str(Global.energy) + "%"
	$energy_bar.value = Global.energy
	$poweruplabel1.text = "DAMAGE UP!" if Global.damage_boosted() else ""
	$poweruplabel2.text = "SPEED UP!" if Global.speed_boosted() else ""

#a big message that disappears by itself
func announce(text: String, color: Color) -> void:
	$level_announce.text = text
	$level_announce.add_theme_color_override("font_color", color)
	$level_announce.visible = true
	$announce_timer.start()

func _on_announce_timer_timeout() -> void:
	$level_announce.visible = false
