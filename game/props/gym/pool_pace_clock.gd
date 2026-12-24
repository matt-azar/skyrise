extends Prop
## A clock for swimmers. Leave on the red hand, come back on the black one.


func _ready() -> void:
	var dial := QuadMesh.new()
	dial.size = Vector2.ONE * 0.94
	var look := ShaderMaterial.new()
	look.shader = load(GymPool.FOLDER + "pool_pace.gdshader") as Shader
	part(dial, Vector3(0, 1.33, 0.052)).material_override = look
	for i: int in 12:
		var angle := TAU * (i + 1) / 12.0
		words(str((i + 1) * 5), 0.09, Vector3(sin(angle) * 0.345, 1.33 + cos(angle) * 0.345, 0.054), Color("1c2b4a"), "bold")
	handle("Give the clock a push", Vector3(1.0, 1.0, 0.2), Vector3(0, 1.33, 0), func(_player: Player) -> void:
		sound("gym_pool_thunk", Vector3(0, 1.3, 0), -8.0, 1.4)
		Captions.say(self, "It keeps perfect time. It has nothing else to do."))
