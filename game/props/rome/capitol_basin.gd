class_name RomeCapitolBasin
extends Prop
## A bronze basin of water with a sponge in it, for the stain.

const SPONGE := &"rome_sponge"
const FULL := 3
const CLEAN := Color("b99a55")
const RED := Color("4a1512")

var dirt := 0

var _sponge: MeshInstance3D
var _water: StandardMaterial3D


func _ready() -> void:
	_water = StandardMaterial3D.new()
	_water.roughness = 0.04
	_water.metallic_specular = 0.7
	var top := CylinderMesh.new()
	top.top_radius = 0.262
	top.bottom_radius = 0.262
	top.height = 0.004
	top.material = _water
	part(top, Vector3(0, 0.535, 0))
	_sponge = part(_shape(CLEAN), Vector3(0.09, 0.515, 0.08))
	handle("Use the basin", Vector3(0.6, 0.24, 0.6), Vector3(0, 0.56, 0), _use)
	remember()
	_color()



func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == SPONGE:
		if int(hands.item.data.get("dirt", 0)) > 0:
			dirt += int(hands.item.data.dirt)
			dirty(hands.item, 0)
			sound("rome_capitol_wring", Vector3(0, 0.5, 0), -5.0)
			_color()
			hands.describe()
		else:
			hands.discard()
			_sponge.visible = true
			sound("rome_capitol_wring", Vector3(0, 0.5, 0), -14.0, 1.2)
	elif _sponge.visible:
		_sponge.visible = false
		var held := Held.new(SPONGE, "Wet sponge", Vector3(0.14, 0.07, 0.1))
		var mesh := MeshInstance3D.new()
		mesh.name = "Sponge"
		mesh.mesh = _shape(CLEAN)
		mesh.position.y = 0.035
		held.add_child(mesh)
		held.pose = Transform3D(Basis.IDENTITY, Vector3(0.22, -0.25, -0.45))
		hands.take(held)
		sound("rome_capitol_wring", Vector3(0, 0.5, 0), -12.0, 1.1)
	else:
		Captions.say(self, "Somebody has already put the sponge back.", 3.0)
		_sponge.visible = true


## Marks a sponge as holding so much, and colors it.
static func dirty(sponge: Held, now: int) -> void:
	sponge.data["dirt"] = now
	sponge.title = "Wet sponge" if now == 0 else ("Red sponge" if now < 3 else "Sponge, full")
	(sponge.get_node(^"Sponge") as MeshInstance3D).mesh = _shape(CLEAN.lerp(RED, now / 3.0))


static func _shape(color: Color) -> Mesh:
	return Blocks.rounded_mesh(Vector3(0.14, 0.07, 0.1), 0.03, "#%s r0.95" % color.to_html(false))


func _color() -> void:
	_water.albedo_color = Color("1d2a2b").lerp(Color("3a0c0c"), clampf(dirt / 8.0, 0.0, 1.0))


func capture() -> Dictionary:
	return {"dirt": dirt}


func restore(state: Dictionary) -> void:
	dirt = int(state.get("dirt", 0))
	_color()
