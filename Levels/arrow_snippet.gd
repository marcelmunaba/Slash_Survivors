class_name ArrowSnippet
extends Node2D
#Arrows that rain over and over on the information page

const PLACES = [Vector2(-90, 20), Vector2(20, 50), Vector2(95, 5)]
const VOLLEY_TIME = 2.4 #seconds

var time: float = 0.0

func _process(delta: float) -> void:
	time -= delta
	if time > 0:
		return
	time = VOLLEY_TIME
	for place: Vector2 in PLACES:
		var mark: ArrowMark = ArrowMark.new()
		mark.position = place
		add_child(mark)
