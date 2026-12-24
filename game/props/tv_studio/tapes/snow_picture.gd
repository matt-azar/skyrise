class_name SnowPicture
extends TapeArt
## An empty channel. Look long enough and the star is nearly there.


func _draw() -> void:
	fill(INK)
	star(Vector2(240, 150), 34, 0.5, INK)
	snow(0.93 - 0.05 * sin(clock * 0.35))
