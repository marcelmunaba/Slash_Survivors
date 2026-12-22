extends Control
#Touch pad for the cleave: press and drag to aim, let go to charge and slash.
#Without dragging, the cleave goes where the player looks

const DEADZONE = 12.0 #pixels to drag before it aims
const REACH = 45.0 #how far the button follows the finger

var finger = -1
@onready var button_start = $Button.position

func _ready():
	process_mode = PROCESS_MODE_ALWAYS #to notice when the finger lets go while the game is paused

func _input(event):
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and not get_tree().paused and event.position.distance_to(center()) < size.x / 2:
			finger = event.index
			Global.cleave_aim = Vector2.ZERO
			Global.cleave_held = true
			Input.action_press("cleave")
			$Button.modulate = Color.GRAY
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			let_go()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		var drag = event.position - center()
		$Button.position = button_start + drag.limit_length(REACH)
		if drag.length() > DEADZONE:
			Global.cleave_aim = drag.normalized()
		get_viewport().set_input_as_handled()

func center():
	return global_position + size / 2

func let_go():
	finger = -1
	Global.cleave_held = false
	Input.action_release("cleave")
	$Button.position = button_start
	$Button.modulate = Color.WHITE

func _exit_tree():
	if finger != -1:
		let_go()
