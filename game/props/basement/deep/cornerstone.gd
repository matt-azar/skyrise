class_name DeepCornerstone
extends Prop
## A dated cornerstone under a crust of lime. Rubbed clean, its date can be read. The
## chamber under the shaft knows which have been read. The face is at +Z.

const ALL := 6

@export var year := "1846"
@export var text := ""
@export var material := "deep_dressed"

var clean := false
var _date: Label3D
var _words: Label3D
var _crust: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	Blocks.add_box(self, "Stone", Vector3(1.05, 0.78, 0.34), Vector3(0, 0.47, 0), material)
	box(Vector3(0.9, 0.62, 0.01), Vector3(0, 0.47, 0.172), "#7b766a r0.85")
	_date = words(year, 0.27, Vector3(0, 0.54, 0.18), Color("171512"), "serif_bold")
	_words = words(text, 0.055, Vector3(0, 0.29, 0.18), Color("171512"), "serif_bold")
	for i: int in 11:
		var lump := part(Shapes.sphere(Vector3(0.36, 0.2, 0.03), Blocks.material("#8b8778 r0.98" if i % 2 else "#77735f r0.98"), 8),
				Vector3(-0.3 + fposmod(i * 0.23, 0.66), 0.28 + fposmod(i * 0.171, 0.42), 0.18))
		lump.rotation.z = i * 1.3
		_crust.append(lump)
	_handle = handle("", Vector3(1.05, 0.9, 0.3), Vector3(0, 0.5, 0.2), _on_used)
	_show()


func _on_used(_player: Player) -> void:
	var waters := DeepWaters.of(self)
	if not clean:
		clean = true
		sound("deep_brush", Vector3(0, 0.5, 0.2), -4.0, 0.8)
		waters.note("stone:" + year)
		fact("deep_stone_" + year)
		_show()
	var read := waters.count("stone:")
	Captions.say(self, "%s. %s" % [year, text.replace("\n", " ").capitalize() if not text.is_empty() else "Nothing else."], 3.5)
	if read == ALL:
		var tween := create_tween()
		tween.tween_interval(3.0)
		await tween.finished
		if is_inside_tree():
			sound("deep_slab", Vector3(0, -3, 0), -6.0, 0.7)
			Captions.say(self, "Far below, stone moves on stone.", 4.0)


func _show() -> void:
	for lump: MeshInstance3D in _crust:
		lump.visible = not clean
	_date.visible = clean
	_words.visible = clean
	_handle.prompt = "Read the cornerstone" if clean else "Rub the stone clean"


func capture() -> Dictionary:
	return {"clean": clean}


func restore(state: Dictionary) -> void:
	clean = state.clean
	_show()
