class_name ThrownSword
extends Node2D
#The sword that is thrown into the hill at the start of the menu's intro. The background already has a
#planted sword in it, which is covered by a piece of hill until this one has landed

const START = Vector2(-42, -44) #from the landing place, in background pixels
const TURNS = 1.25
const MIDDLE = Vector2(40, 40) #of the picture
const TIP = Vector2(40, 51) #where it enters the hill
const WOBBLE = 0.16 #radians

@onready var place: Vector2 = $sword.position

func _ready() -> void:
	fly(0)

#from 0 = out of view to 1 = in the hill
func fly(done: float) -> void:
	var left: Vector2 = START * Vector2(1 - done, 1 - pow(done, 1.6)) #falls faster and faster
	$sword.position = place + left.round()
	turn(-TAU * TURNS * (1 - done), MIDDLE)

func land() -> void:
	fly(1)
	$dirt.burst()

#shakes from 0 = just landed to 1 = standing still
func wobble(done: float) -> void:
	turn(WOBBLE * (1 - done) * sin(done * TAU * 3), TIP)

func turn(angle: float, pivot: Vector2) -> void:
	$sword.material.set_shader_parameter("angle", angle)
	$sword.material.set_shader_parameter("pivot", pivot)
