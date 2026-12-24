class_name RomeFieldCassius
extends Prop
## The stone on the hill where Cassius waited for news: his cloak, folded, and his helmet. Once
## Pindarus has told him something, a wreath of victory hangs on the spear beside it.

const SPEAR := Vector3(0.62, 0, -0.12)
const REST := Vector3(-0.02, 0.5, 0.02)

var laid := false
var came := false

var _hung: Node3D
var _laid: Node3D
var _take: Interactable
var _lay: Interactable
var _voice: Voice


func _ready() -> void:
	_hung = pivot(SPEAR + Vector3(0, 1.32, 0.03))
	_hung.rotation.x = PI / 2 - 0.12
	wreath(self, _hung)
	_laid = pivot(REST)
	wreath(self, _laid)
	_take = handle("Take the wreath of victory", Vector3(0.36, 0.4, 0.2), SPEAR + Vector3(0, 1.25, 0.03), _on_take)
	_lay = handle("Cassius’s cloak", Vector3(0.7, 0.4, 0.5), Vector3(0, 0.45, 0), _on_lay)
	_voice = Voice.add_to(self, Vector3(0, 1.2, 0))
	remember()
	_show()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"pindarus" and not came:
				came = true
				_show())


## Leaves and small dark berries, 0.26 m across, lying flat.
static func wreath(prop: Prop, to: Node3D) -> void:
	var path: Array[Vector3] = []
	for i: int in 23:
		var a := 0.3 + i * (TAU - 0.6) / 22.0
		path.append(Vector3(sin(a) * 0.11, 0.012 + 0.004 * sin(a * 5.0), cos(a) * 0.11))
	prop.tube(path, 0.005, "#4a3a20 r0.9", to)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 44:
		var a := 0.32 + i * (TAU - 0.64) / 43.0
		var out := 1.0 if i % 2 == 0 else -1.0
		var foot := Vector3(sin(a) * 0.11, 0.014, cos(a) * 0.11)
		var along := Vector3(cos(a), 0, -sin(a)) * (1.0 if a < PI else -1.0)
		var side := Vector3(sin(a), 0, cos(a)) * out
		var way := (along + side * 0.75 + Vector3.UP * 0.35).normalized()
		var across := way.cross(Vector3.UP).normalized() * 0.011
		var tip := foot + way * 0.058
		var middle := foot + way * 0.028 + Vector3.UP * 0.004
		for corners: Array in [[foot, middle - across, tip], [foot, tip, middle + across]]:
			for corner: Vector3 in corners:
				tool.set_normal((Vector3.UP + side * 0.3).normalized())
				tool.add_vertex(corner)
	var leaves := tool.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("4b5f2a")
	paint.roughness = 0.55
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	leaves.surface_set_material(0, paint)
	prop.part(leaves, Vector3.ZERO, to)


func capture() -> Dictionary:
	return {"laid": laid, "came": came}


func restore(state: Dictionary) -> void:
	laid = bool(state.get("laid", false))
	came = bool(state.get("came", false))
	_show()


func _on_take(player: Player) -> void:
	var held := Held.new(&"victory_wreath", "Wreath of victory", Vector3(0.26, 0.05, 0.26))
	wreath(self, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.3, 0)), Vector3(0.22, -0.27, -0.55))
	Hands.of(player).take(held)
	sound("greenhouse_rustle", SPEAR + Vector3.UP, -6.0)
	came = false
	_show()


func _on_lay(player: Player) -> void:
	if Hands.has(self, "victory_wreath"):
		Hands.of(player).discard()
		laid = true
		sound("greenhouse_rustle", REST, -4.0)
		_voice.speak("rome_field/last_roman")
	elif laid:
		laid = false
		came = true
		Captions.say(self, "You hang the wreath up again.")
	else:
		Captions.say(self, "This is Cassius’s cloak, folded. “This is my birth-day; as this very day Was Cassius born.”")
	_show()


func _show() -> void:
	_hung.visible = came
	_take.enabled = came
	_laid.visible = laid
	_lay.prompt = "Lift the wreath" if laid else "Cassius’s cloak"
