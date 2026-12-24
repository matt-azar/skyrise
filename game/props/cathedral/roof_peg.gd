class_name CathedralRoofPeg
extends Prop
## An oak peg somebody left standing out of a joint, with the maul beside it. Four blows send it home.

const BLOWS := 4
const PEG := Vector3(0, 1.42, 0.13)

var blows := 0

var _peg: MeshInstance3D
var _maul: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_peg = part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.1), Vector2(0.018, -0.1), Vector2(0.021, 0.1), Vector2(0, 0.105)]), Blocks.material(CathedralRoof.ASH), 8), PEG)
	_peg.rotation.x = PI / 2.0
	_maul = pivot(Vector3(0.2, 0.0, 0.2))
	var maul := part(CathedralRoof.mallet(), Vector3.ZERO, _maul)
	maul.scale = Vector3(1.7, 2.6, 1.7)
	_maul.rotation = Vector3(-0.22, 0.4, 0)
	_handle = handle("Drive the peg home", Vector3(0.24, 0.3, 0.3), PEG + Vector3(0, 0, 0.06), func(_player: Player) -> void: _strike())
	_show()


func capture() -> Variant:
	return blows


func restore(state: Variant) -> void:
	blows = clampi(int(state), 0, BLOWS)
	_show()


func _show() -> void:
	_peg.position.z = PEG.z + 0.085 * (1.0 - blows / float(BLOWS))
	_handle.enabled = blows < BLOWS


func _strike() -> void:
	_handle.enabled = false
	var rest := _maul.transform
	var ready_ := Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)), PEG + Vector3(0, -0.52, 0.62))
	var hit := Transform3D(Basis.from_euler(Vector3(-1.1, 0, 0)), PEG + Vector3(0, -0.27, 0.62))
	var swing := create_tween()
	swing.tween_property(_maul, "transform", ready_, 0.3).set_trans(Tween.TRANS_SINE)
	swing.tween_property(_maul, "transform", hit, 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await swing.finished
	blows += 1
	sound("cathedral_roof_peg", PEG, -4.0, 1.0 + 0.09 * blows)
	_show()
	_handle.enabled = false
	var back := create_tween()
	back.tween_property(_maul, "transform", rest, 0.45).set_trans(Tween.TRANS_SINE)
	await back.finished
	_handle.enabled = blows < BLOWS
	if blows >= BLOWS:
		Captions.say(self, "Home. Six hundred years, give or take, before it wants another.", 4.0)
