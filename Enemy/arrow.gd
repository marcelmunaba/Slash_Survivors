class_name Arrow
extends Area2D

const SPEED = 260.0 #the player walks at 150, so arrows can be sidestepped
const ELITE_SPEED = 330.0
const GLOW = Color(2.4, 0.9, 0.45)
const LIFETIME = 2.5

var damage: int = 5
var speed: float = SPEED
var direction: Vector2 = Vector2.LEFT
var age: float = 0.0

#call before adding the arrow to the scene
func aim(from: Vector2, target: Vector2) -> void:
	direction = (target - from).normalized()
	position = from
	rotation = direction.angle() + PI #the arrow art points left

#from an elite archer
func glow() -> void:
	speed = ELITE_SPEED
	modulate = GLOW

func _ready() -> void:
	$AnimatedSprite2D.play("side")

func _physics_process(delta: float) -> void:
	position += direction * speed * delta
	age += delta
	if age > LIFETIME:
		queue_free()

#arrows only see the player's arrow_hitbox, which covers the whole drawn body
func _on_area_entered(area: Area2D) -> void:
	if is_queued_for_deletion():
		return
	area.get_parent().take_arrow(damage, direction)
	queue_free()
