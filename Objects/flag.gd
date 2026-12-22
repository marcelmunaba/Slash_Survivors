extends StaticBody2D

#each flag has its own animation: 1 to 4
func play_flag(id: int) -> void:
	$AnimatedSprite2D.play(str(id))
