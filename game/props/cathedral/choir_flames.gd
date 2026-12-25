class_name CathedralChoirFlames
## The flame that every candle of the choir has. Its foot is at the origin.

const HEIGHT := 0.045

static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh == null:
		var material := ShaderMaterial.new()
		material.shader = load("res://game/props/cathedral/choir_flame.gdshader") as Shader
		var outline := PackedVector2Array([Vector2(0, 0), Vector2(0.0045, 0.004), Vector2(0.0072, 0.012), Vector2(0.0062, 0.022), Vector2(0.0032, 0.034), Vector2(0, HEIGHT)])
		_mesh = Shapes.lathe(outline, material, 8)
	return _mesh
