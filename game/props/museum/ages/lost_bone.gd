extends Prop
## One of the running cat's missing bones, lying where somebody left it.

const GROUP := &"museum_lost_bones"

@export var bone := "humerus"

var returned := false

var _model: Node3D
var _tag: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_model = CatBones.model(bone)
	_model.position.y = 0.035
	if bone != "pelvis":
		_model.rotation = Vector3(0, 0, PI / 2.0)
	add_child(_model)
	_tag = _make_tag(self)
	Blocks.light_from_probes(self)
	_handle = handle("Pick up " + CatBones.BONES[bone].to_lower(), Vector3(0.36, 0.14, 0.2), Vector3(0, 0.07, 0), _take)


func capture() -> Dictionary:
	return {"returned": returned}


func restore(state: Dictionary) -> void:
	if state.get("returned", false):
		give_back(bone)


## The cat calls this on every bone's old place when a bone is back.
func give_back(which: String) -> void:
	if which == bone:
		returned = true
		_hide()


func _hide() -> void:
	_model.visible = false
	_tag.visible = false
	_handle.enabled = false


func _take(player: Player) -> void:
	_hide()
	sound("museum_ages_bone", Vector3.ZERO, -10.0)
	var held := Held.new(StringName("cat_bone:" + bone), CatBones.BONES[bone], Vector3(0.3, 0.07, 0.1))
	var model := CatBones.model(bone)
	model.position.y = 0.035
	model.rotation = Vector3(0, 0, 0.0 if bone == "pelvis" else PI / 2.0)
	held.add_child(model)
	_make_tag(held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.5, 0.15)), Vector3(0.12, -0.24, -0.5))
	held.verb = "Read tag"
	held.on_use = func(_by: Player) -> void:
		Captions.say(self, "\"%s, running cat. Please return to the Hall of Ages.\"" % CatBones.BONES[bone])
	Hands.of(player).take(held)


func _make_tag(parent: Node3D) -> Node3D:
	var tag := pivot(Vector3(0.06, 0.012, 0.075), parent)
	tag.rotation.y = 0.4
	box(Vector3(0.06, 0.002, 0.034), Vector3.ZERO, "#e2d3a4 r0.9", tag)
	box(Vector3(0.04, 0.001, 0.002), Vector3(0.004, 0.0015, -0.005), "#2a2622", tag)
	box(Vector3(0.034, 0.001, 0.002), Vector3(0, 0.0015, 0.004), "#2a2622", tag)
	return tag
