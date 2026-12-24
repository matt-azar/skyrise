extends Prop
## A tall sheet of polished tin. It shows what the player has on, and never a face.

const WIDE := 0.84
const HIGH := 1.86
const LINES: Array[String] = [
	"A shape, with a warm patch where a face would go.",
	"Somebody about your height, a long way under water.",
	"The tin has seen every king of England and one Caesar, and could not tell you which was which.",
]

var _tin: ShaderMaterial
var _looks := 0


func _ready() -> void:
	add_to_group(RomeTiringWorn.GROUP)
	_tin = ShaderMaterial.new()
	_tin.shader = load("res://game/props/rome/tiring_mirror.gdshader") as Shader
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, HIGH)
	quad.material = _tin
	var glass := part(quad, Vector3(0, 0.14 + HIGH / 2.0, 0.031))
	glass.rotation.x = -0.05
	handle("Look in the mirror", Vector3(WIDE, HIGH, 0.06), Vector3(0, 1.08, 0.05), func(_player: Player) -> void:
		var worn := RomeTiringWorn.garment_on(self)
		var on := RomeTiringWorn.hat_on(self)
		if worn.is_empty() and on.is_empty():
			Captions.say(self, LINES[_looks % LINES.size()])
		else:
			var names: Array[String] = []
			if not worn.is_empty():
				names.append(String(RomeTiringClothes.GARMENTS[worn][3]))
			if not on.is_empty():
				names.append(String(RomeTiringClothes.HATS[on][1]))
			Captions.say(self, "It shows %s. Whoever is inside is not mentioned." % " and ".join(names))
		_looks += 1)
	var near := VisibleOnScreenNotifier3D.new()
	near.aabb = AABB(Vector3(-0.5, 0, -0.1), Vector3(1, 2.1, 0.3))
	near.screen_entered.connect(func() -> void: set_process(true))
	near.screen_exited.connect(func() -> void: set_process(false))
	add_child(near)
	show_clothes()
	set_process(false)


func show_clothes() -> void:
	var worn := RomeTiringWorn.garment_on(self)
	var on := RomeTiringWorn.hat_on(self)
	_tin.set_shader_parameter(&"cloak", Color(String(RomeTiringClothes.GARMENTS[worn][0])) if not worn.is_empty() else Color(0.13, 0.12, 0.13))
	_tin.set_shader_parameter(&"hat", Color(String(RomeTiringClothes.HATS[on][0])) if not on.is_empty() else Color.BLACK)
	_tin.set_shader_parameter(&"hat_size", 0.0 if on.is_empty() else (0.35 if on in ["laurel", "nightcap"] else 1.0))


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var here := to_local(player.global_position)
	_tin.set_shader_parameter(&"who", Vector2(here.x / maxf(here.z, 0.4) * 1.1, 0))
	_tin.set_shader_parameter(&"near", clampf(1.6 - here.z * 0.42, 0.0, 1.0) if here.z > 0.0 else 0.0)
	_tin.set_shader_parameter(&"sway", sin(Time.get_ticks_msec() * 0.0011) * 0.025)
