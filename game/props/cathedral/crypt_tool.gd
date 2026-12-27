class_name CathedralCryptTool
extends Prop
## One thing that belongs on its shelf and can be carried off: the oil and the taper for the sanctuary
## lamp, the ewer for the font, a lantern. There is only one of each, so taking it again fetches it back.

const PLACES := "cathedral_crypt_" ## What every id starts with
const EWER := "res://art/models/cathedral_crypt_ewer/cathedral_crypt_ewer.gltf"
const NAMES: Dictionary[String, String] = {
	"oil": "Oil can", "taper": "Lit taper", "ewer": "Ewer", "lantern": "Lantern",
}

@export var tool := "oil"

var item: Held
var lit := false ## The lantern

var _handle: Interactable
var _flame: MultiMeshInstance3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group(PLACES + tool)
	item = _make()
	add_child(item)
	var size := item.size.max(Vector3.ONE * 0.13)
	_handle = handle("", size, Vector3(0, item.size.y / 2.0, 0), _use)
	_name()
	if tool == "lantern":
		remember()


func _name() -> void:
	_handle.prompt = ("Put back the " if item.get_parent() != self else "Take the ") + NAMES[tool].to_lower()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item == item:
		hands.give()
		item.transform = Transform3D.IDENTITY
		add_child(item)
		Blocks.light_from_probes(item)
	else:
		var lying := item.get_parent()
		if lying != self and lying is Hands.Dropped:
			lying.remove_child(item)
			lying.queue_free()
		hands.take(item)
	sound("cathedral_crypt_silver" if tool != "lantern" else "cathedral_crypt_lift", Vector3.ZERO, -14.0, 1.3)
	_name()


func _make() -> Held:
	var made := Held.new(StringName(PLACES + tool), NAMES[tool], Vector3(0.12, 0.14, 0.12))
	match tool:
		"oil":
			made.size = Vector3(0.13, 0.17, 0.13)
			made.pose = Transform3D(Basis.from_euler(Vector3(0.1, 1.9, 0)), Vector3(0.2, -0.3, -0.48))
			lathe([Vector2(0, 0), Vector2(0.058, 0), Vector2(0.06, 0.006), Vector2(0.055, 0.05), Vector2(0.028, 0.09), Vector2(0.018, 0.105), Vector2(0.022, 0.112), Vector2(0.012, 0.122), Vector2(0, 0.124)], Vector3.ZERO, "#a8843f r0.32 m0.9", made)
			tube([Vector3(0.045, 0.04, 0), Vector3(0.085, 0.075, 0), Vector3(0.115, 0.13, 0), Vector3(0.138, 0.15, 0)], 0.006, "#a8843f r0.32 m0.9", made)
			tube([Vector3(-0.045, 0.06, 0), Vector3(-0.085, 0.075, 0), Vector3(-0.08, 0.03, 0), Vector3(-0.055, 0.02, 0)], 0.005, "#a8843f r0.32 m0.9", made)
		"taper":
			made.size = Vector3(0.07, 0.24, 0.07)
			made.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 0, -0.1)), Vector3(0.18, -0.3, -0.45))
			lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.034, 0.005), Vector2(0.012, 0.009), Vector2(0.01, 0.03), Vector2(0, 0.03)], Vector3.ZERO, "#a8843f r0.32 m0.9", made)
			cylinder(0.0055, 0.2, Vector3(0, 0.125, 0), "#e8dcbd r0.55", made)
			var points: Array[Vector3] = [Vector3(0, 0.225, 0)]
			CathedralCryptFlames.add(made, points, 0.9)
		"ewer":
			made.size = Vector3(0.16, 0.33, 0.13)
			made.pose = Transform3D(Basis.from_euler(Vector3(0.12, -0.5, 0)), Vector3(0.24, -0.42, -0.55))
			made.data["water"] = 0.0
			var jug := (load(EWER) as PackedScene).instantiate() as Node3D
			jug.scale = Vector3.ONE * 1.9
			made.add_child(jug)
		"lantern":
			made.size = Vector3(0.14, 0.24, 0.14)
			made.pose = Transform3D(Basis.IDENTITY, Vector3(0.27, -0.42, -0.5))
			for y: float in [0.0, 0.17]:
				lathe([Vector2(0, 0), Vector2(0.066, 0), Vector2(0.07, 0.006), Vector2(0.066, 0.014), Vector2(0, 0.016)], Vector3(0, y, 0), "#25272a r0.55 m0.7", made)
			lathe([Vector2(0.066, 0), Vector2(0.03, 0.045), Vector2(0.022, 0.05), Vector2(0.022, 0.062), Vector2(0, 0.064)], Vector3(0, 0.184, 0), "#25272a r0.55 m0.7", made)
			for i: int in 6:
				cylinder(0.0035, 0.16, Vector3(0.062 * cos(i * TAU / 6.0), 0.092, 0.062 * sin(i * TAU / 6.0)), "#25272a r0.55 m0.7", made)
			tube([Vector3(0.05, 0.2, 0), Vector3(0.055, 0.27, 0), Vector3(0, 0.31, 0), Vector3(-0.055, 0.27, 0), Vector3(-0.05, 0.2, 0)], 0.0035, "#25272a r0.55 m0.7", made)
			cylinder(0.018, 0.06, Vector3(0, 0.045, 0), "#e8dcbd r0.55", made)
			var wick: Array[Vector3] = [Vector3(0, 0.076, 0)]
			_flame = CathedralCryptFlames.add(made, wick, 1.5)
			_light = lamp(Vector3(0, 0.13, -0.05), Color("ffb56b"), 1.1, 6.0, made)
			made.on_use = func(_player: Player) -> void: _show(not lit)
			item = made
			_show(false)
	return made


func _show(now: bool) -> void:
	lit = now
	_flame.visible = now
	_light.visible = now
	item.verb = "Put it out" if now else "Light it"
	if item.get_parent() is Hands:
		(item.get_parent() as Hands).describe()
		Sounds.play(self, "cathedral_crypt_light" if now else "cathedral_crypt_out", Vector3.ZERO, -10.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_show(bool(state))
