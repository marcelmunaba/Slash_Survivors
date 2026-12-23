class_name Arrow
extends Area2D

const SPEED = 260 #the player walks at 150, so arrows can be sidestepped
const LIFETIME = 2.5

var damage: int = 5
var direction: Vector2 = Vector2.LEFT
var age: float = 0.0

#call before adding the arrow to the scene
func aim(from: Vector2, target: Vector2) -> void:
	direction = (target - from).normalized()
	position = from
	rotation = direction.angle() + PI #the arrow art points left

func _ready() -> void:
	$AnimatedSprite2D.play("side")

func _physics_process(delta: float) -> void:
	position += direction * SPEED * delta
	age += delta
	if age > LIFETIME:
		queue_free()

#arrows only see the player's arrow_hitbox, which covers the whole drawn body
func _on_area_entered(area: Area2D) -> void:
	if is_queued_for_deletion():
		return
	area.get_parent().take_arrow(damage, direction)
	queue_free()
