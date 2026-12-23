class_name HeroEyes
extends BurningEyes
#While DAMAGE UP lasts, his eyes burn and the sword glows red

const SWORD = Color(2.4, 0.75, 0.4)

@onready var hero: Hero = get_parent()
@onready var player: Player = hero.get_parent()

func _init() -> void:
	super(HeroPoses.EYES, HeroPoses.SPRITE_PIXEL, Vector2.ONE * HeroPoses.FRAME_SIZE)

func _process(delta: float) -> void:
	burning = Global.damage_boosted() and not player.dead
	super(delta)
	hero.sword.self_modulate = Color.WHITE.lerp(SWORD, strength * (0.8 + 0.2 * sin(time * 9))) #not modulate, the cleave uses that
