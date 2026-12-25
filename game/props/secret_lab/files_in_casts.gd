extends LabFilesInside
## Two plaster casts of footprints, a left and a right.

var _casts: Array[MeshInstance3D] = []
var _takes: Array[Interactable] = []
var _gone := [false, false]


func fill() -> void:
	straw(40, 0.2)
	paper("casts_tag", Vector3(0.0, 0.235, 0.24))
	for i: int in 2:
		var at := Vector3((i - 0.5) * 0.34, 0.225, -0.06)
		_casts.append(crate.part(_cast(i).build(), at, self))
		_casts[-1].rotation.y = [0.08, -0.06][i]
		var take := use("", Vector3(0.24, 0.12, 0.38), at + Vector3(0, 0.03, 0), _take.bind(i))
		take.name = "Cast%d" % (i + 1)
		_takes.append(take)
	_show()


## A slab of plaster with the shoe standing up out of it.
static func _cast(i: int) -> LabFilesArt:
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.19, 0.03, 0.35), 0.012, Vector3(0, 0.015, 0), "#d8d2c2 r0.95")
	var side := 1.0 if i == 1 else -1.0
	var sole := PackedVector2Array()
	var heel := PackedVector2Array()
	for k: int in 16:
		var a := TAU * k / 16.0
		sole.append(Vector2(cos(a) * 0.047 + side * 0.006 * sin(a), sin(a) * 0.082 + 0.045))
		heel.append(Vector2(cos(a) * 0.033, sin(a) * 0.036 - 0.1))
	for shape: PackedVector2Array in [sole, heel]:
		art.prism(shape, 0.012, Vector3(0, 0.035, 0), "#e6e1d3 r0.95", Vector3(-90, 0, 0))
	art.text(["48-031 L", "48-031 R"][i], 0.014, Vector3(0, 0.0305, 0.16), "#4a463c r0.9", "typed", Vector3(-90, 0, 0))
	return art


func _take(player: Player, i: int) -> void:
	if _gone[i]:
		if Hands.has(self, "lab_files_cast_%d" % i):
			Hands.of(player).discard()
			_gone[i] = false
	else:
		_gone[i] = true
		var held := LabFilesKit.held(StringName("lab_files_cast_%d" % i), ["Plaster cast, left shoe", "Plaster cast, right shoe"][i], _cast(i), Vector3(0.19, 0.05, 0.35))
		held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.0, 0.0)), Vector3(0.12, -0.2, -0.5))
		Hands.of(player).take(held)
	hear("lab_files_tin", -16.0, 0.6)
	_show()


func opened() -> void:
	for i: int in 2: # One that was put down somewhere else is back.
		_gone[i] = _gone[i] and Hands.has(self, "lab_files_cast_%d" % i)
	_show()


func _show() -> void:
	for i: int in 2:
		_casts[i].visible = not _gone[i]
		_takes[i].prompt = "Put the cast back" if _gone[i] else ["Take the left cast", "Take the right cast"][i]
