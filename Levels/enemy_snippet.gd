class_name EnemySnippet
extends Node2D
#An enemy that walks and attacks over and over on the information page, with the pictures of his real scene

const WALK_TIME = 1.6 #seconds

var sprite: AnimatedSprite2D
var steps: Array = [] #animation, frame (-1 = the whole animation) and seconds
var step: int = -1
var time: float = 0.0

#takes the picture out of the enemy
func _init(enemy: Enemy) -> void:
	sprite = enemy.get_node("AnimatedSprite2D")
	enemy.remove_child(sprite)
	sprite.owner = null
	sprite.position = Vector2.ZERO
	sprite.scale *= enemy.scale
	sprite.self_modulate = Color.WHITE
	add_child(sprite)
	steps = [["walk_side", -1, WALK_TIME]]
	if sprite.sprite_frames.has_animation("windup_side"): #the commander
		for i in 4:
			steps.append(["windup_side", i, 0.2])
		steps += [["attack_side", 1, 0.25], ["attack_side", 0, 0.4]]
	elif enemy is MeleeEnemy:
		steps += [["attack_side", 1, 0.6], ["attack_side", 2, 0.25], ["attack_side", 0, 0.3]]
	else:
		steps += [["attack_side", -1, 0.8], ["idle_side", -1, 0.5]]

func _process(delta: float) -> void:
	time -= delta
	if time > 0:
		return
	step = (step + 1) % steps.size()
	time = steps[step][2]
	sprite.play(steps[step][0])
	if steps[step][1] >= 0:
		sprite.pause()
		sprite.frame = steps[step][1]
