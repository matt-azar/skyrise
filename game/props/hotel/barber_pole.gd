extends Prop
## A barber pole that is always turning.


func _ready() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/hotel/barber_pole.gdshader") as Shader
	part(Shapes.lathe(PackedVector2Array([Vector2(0.062, -0.26), Vector2(0.062, 0.26)]), look), Vector3(0, 0, 0.13))
