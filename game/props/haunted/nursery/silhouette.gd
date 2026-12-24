class_name HauntedSilhouette
extends HauntedNursery
## A cut-paper profile in an oval frame. It faces the other way when nobody is
## looking, and Pip's is empty while she is hiding. The origin is on the wall.

## josiah, adelaide, ambrose or pip.
@export var who := "pip"
@export var title := "Philippa, aged seven"

## A face in profile, from the brow down to the chin, facing +X.
const FACE: Array[Vector2] = [Vector2(0.02, 0.098), Vector2(0.044, 0.08), Vector2(0.05, 0.062), Vector2(0.046, 0.05), Vector2(0.05, 0.04), Vector2(0.066, 0.02), Vector2(0.063, 0.013), Vector2(0.052, 0.012), Vector2(0.051, 0.004), Vector2(0.058, -0.003), Vector2(0.053, -0.01), Vector2(0.057, -0.017), Vector2(0.047, -0.025), Vector2(0.05, -0.038), Vector2(0.038, -0.052)]

var _cut: Node3D


func _ready() -> void:
	var root := pivot(Vector3.ZERO)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.118, 0), Vector2(0.15, 0), Vector2(0.154, 0.01), Vector2(0.146, 0.022), Vector2(0.132, 0.018), Vector2(0.126, 0.024), Vector2(0.12, 0.018), Vector2(0.118, 0.008)]), Blocks.material("haunted_wood"), 36, Vector2(1.0, 1.28)), Vector3.ZERO, root).rotation.x = PI / 2.0
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.121, 0), Vector2(0.121, 0.012), Vector2(0.117, 0.012)]), Blocks.material("haunted_brass"), 36, Vector2(1.0, 1.28)), Vector3.ZERO, root).rotation.x = PI / 2.0
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.12, 0.004), Vector2(0, 0.004)]), Blocks.material("#d8cdb2 r0.9"), 36, Vector2(1.0, 1.28)), Vector3.ZERO, root).rotation.x = PI / 2.0
	fuse(root)
	_cut = pivot(Vector3(0, 0.0, 0.0065))
	part(HauntedShapes.prism(_profile(), 0.002, Blocks.material("#14100f r0.9")), Vector3(0, 0.008, 0), _cut)
	_cut.scale = Vector3.ONE * (0.98 if who == "pip" else 1.12)
	handle("Look at the picture", Vector3(0.3, 0.38, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void:
		say(title if _cut.visible else "The frame is empty. She is out."))
	HauntedHouse.behind_back(self, 13.0, Vector3.ZERO, func() -> void:
		if away() < 12.0:
			_cut.scale.x = -_cut.scale.x)
	if who == "pip":
		FloorManager.when_complete(_listen)


func _listen() -> void:
	var there := house()
	if there != null:
		there.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"pip_hides":
				_cut.hide()
			elif what == &"pip_found":
				_cut.show())


func _profile() -> PackedVector2Array:
	var made := PackedVector2Array(FACE)
	if who == "josiah": # A square beard.
		made.resize(12)
		made.append_array(PackedVector2Array([Vector2(0.06, -0.03), Vector2(0.056, -0.075), Vector2(0.03, -0.088)]))
	elif who == "ambrose": # A pointed one, and spectacles.
		made.append_array(PackedVector2Array([Vector2(0.05, -0.068), Vector2(0.03, -0.058)]))
	made.append_array(PackedVector2Array([Vector2(0.012, -0.058), Vector2(0.012, -0.082), Vector2(0.045, -0.1), Vector2(0.066, -0.122), Vector2(-0.07, -0.122), Vector2(-0.052, -0.095), Vector2(-0.03, -0.07)]))
	match who:
		"pip": # Ringlets and a bow.
			made.append_array(PackedVector2Array([Vector2(-0.05, -0.085), Vector2(-0.066, -0.06), Vector2(-0.056, -0.045), Vector2(-0.072, -0.02), Vector2(-0.06, 0.0), Vector2(-0.076, 0.03), Vector2(-0.066, 0.055), Vector2(-0.092, 0.07), Vector2(-0.09, 0.105), Vector2(-0.058, 0.088), Vector2(-0.042, 0.118), Vector2(-0.028, 0.092)]))
		"adelaide": # Hair up, and a high comb.
			made.append_array(PackedVector2Array([Vector2(-0.028, -0.04), Vector2(-0.05, -0.02), Vector2(-0.058, 0.01), Vector2(-0.092, 0.022), Vector2(-0.104, 0.05), Vector2(-0.09, 0.078), Vector2(-0.064, 0.08), Vector2(-0.055, 0.108), Vector2(-0.03, 0.112), Vector2(-0.02, 0.102)]))
		_:
			made.append_array(PackedVector2Array([Vector2(-0.034, -0.03), Vector2(-0.056, 0.0), Vector2(-0.062, 0.04), Vector2(-0.05, 0.08), Vector2(-0.02, 0.102)]))
	return made
