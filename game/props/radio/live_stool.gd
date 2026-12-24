extends Prop
## A round stool.


func _ready() -> void:
	var top := pivot(Vector3(0, 0.62, 0))
	lathe([Vector2(0, 0), Vector2(0.16, 0), Vector2(0.178, 0.012), Vector2(0.182, 0.035), Vector2(0.172, 0.058), Vector2(0.14, 0.068), Vector2(0, 0.062)], Vector3.ZERO, "#b8532a r0.55", top)
	lathe([Vector2(0.176, 0.002), Vector2(0.186, 0.006), Vector2(0.186, 0.014), Vector2(0.176, 0.018)], Vector3.ZERO, "chrome", top)
	for i: int in 4: # Seams.
		var seam := box(Vector3(0.004, 0.003, 0.165), Vector3(0, 0.0655, 0), "#7c3418 r0.7", top)
		seam.rotation.y = PI / 4.0 * i
	lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.012, 0.005), Vector2(0, 0.006)], Vector3(0, 0.063, 0), "#7c3418 r0.6", top)
