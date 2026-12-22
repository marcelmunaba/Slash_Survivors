extends Area2D

const SPEED = 260 #the player walks at 150, so arrows can be sidestepped
const LIFETIME = 2.5

var damage = 5
var direction = Vector2.LEFT
var age = 0.0

#call before adding the arrow to the scene
func aim(from, target):
	direction = (target - from).normalized()
	position = from
	rotation = direction.angle() + PI #the arrow art points left

func _ready():
	$AnimatedSprite2D.play("side")

func _physics_process(delta):
	position += direction * SPEED * delta
	age += delta
	if age > LIFETIME:
		queue_free()

func _on_body_entered(body):
	if is_queued_for_deletion():
		return
	body.take_damage(damage)
	queue_free()
