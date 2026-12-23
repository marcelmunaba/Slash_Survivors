class_name HealEffect
extends Node2D
#A health powerup: the bar glows green, the new part lights up and plus signs rise from it

const BAR = Rect2(107, 32, 196, 42) #on the screen
const TIME = 1.1 #seconds
const CELL = 4.0
const GREEN = Color(0.35, 1, 0.55)
const PLUSES = 7

var from: float #share of the bar before and after
var to: float
var time: float = 0.0
var places: Array = [] #x, when it starts (0 to 0.4) and how big it is, by plus sign

func _init(health_before: int, health_now: int) -> void:
	from = health_before / float(Global.max_health)
	to = health_now / float(Global.max_health)
	for i in PLUSES:
		places.append(Vector3((i + randf()) / PLUSES, randf() * 0.4, 1 + i % 2))

func _process(delta: float) -> void:
	time += delta
	if time > TIME:
		queue_free()
	queue_redraw()

func _draw() -> void:
	var done: float = clampf(time / TIME, 0, 1)
	var fade: float = 1 - done
	#the glow around the bar, in steps like the pictures
	for i in 4:
		draw_rect(BAR.grow(CELL * i + CELL / 2), Color(GREEN, fade * (0.8 - i * 0.2)), false, CELL)
	draw_rect(BAR, Color(GREEN, 0.35 * fade))
	#what he got back
	var inside: Rect2 = BAR.grow_individual(-8, -8, -8, -8)
	var new_part: Rect2 = Rect2(inside.position.x + inside.size.x * from, inside.position.y, inside.size.x * (to - from), inside.size.y)
	draw_rect(new_part, Color(GREEN.lightened(0.5), fade))
	for place: Vector3 in places:
		var age: float = (done - place.y) / 0.6
		if age > 0 and age < 1:
			var middle: Vector2 = Vector2(BAR.position.x + BAR.size.x * place.x, BAR.end.y - 10 - age * 50).snapped(Vector2.ONE * CELL)
			draw_plus(middle, CELL * place.z, Color(GREEN.lightened(0.3), 1 - age))

func draw_plus(middle: Vector2, arm: float, color: Color) -> void:
	draw_rect(Rect2(middle - Vector2(arm * 1.5, arm / 2), Vector2(arm * 3, arm)), color)
	draw_rect(Rect2(middle - Vector2(arm / 2, arm * 1.5), Vector2(arm, arm)), color)
	draw_rect(Rect2(middle + Vector2(-arm / 2, arm / 2), Vector2(arm, arm)), color)
