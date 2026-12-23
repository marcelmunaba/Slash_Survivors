extends Control
#Touch pad for the cleave: press and drag to aim, let go to charge and slash.
#Without dragging, the cleave goes where the player looks

const DEADZONE = 12.0 #pixels to drag before it aims
const REACH = 45.0 #how far the button follows the finger

var finger: int = -1 #the one on the pad, -1 = none
var cleave: Cleave: #the player's, looked up when it is first needed
	get:
		if cleave == null:
			cleave = get_tree().get_first_node_in_group("cleave")
		return cleave
@onready var button_start: Vector2 = $Button.position

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS #to notice when the finger lets go while the game is paused

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and finger == -1 and not get_tree().paused and event.position.distance_to(center()) < size.x / 2:
			finger = event.index
			cleave.pad_aim = Vector2.ZERO
			cleave.pad_held = true
			Input.action_press("cleave")
			$Button.modulate = Color.GRAY
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == finger:
			let_go()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == finger:
		var drag: Vector2 = event.position - center()
		$Button.position = button_start + drag.limit_length(REACH)
		if drag.length() > DEADZONE:
			cleave.pad_aim = drag.normalized()
		get_viewport().set_input_as_handled()

func center() -> Vector2:
	return global_position + size / 2

func let_go() -> void:
	finger = -1
	cleave.pad_held = false
	Input.action_release("cleave")
	$Button.position = button_start
	$Button.modulate = Color.WHITE

func _exit_tree() -> void:
	if finger != -1:
		let_go()
