class_name LabFrontCard
extends Node3D
## The visitor's clearance card, with a stamp for each room that was satisfied.
## `held` makes one to carry.

const ID := &"clearance_card"

var _marks: Array[Label3D] = []


static func held() -> Held:
	var size := LabFrontKit.size_of("card")
	var item := Held.new(ID, "Clearance card", Vector3(size.x, 0.004, size.y))
	item.verb = "Look at it"
	item.mass = 0.005
	var near := [false]
	var away := Transform3D(Basis.from_euler(Vector3(-0.35, 0.3, -0.12)), Vector3(0.17, -0.15, -0.32))
	var close := Transform3D(Basis.from_euler(Vector3(-0.05, 0, 0)), Vector3(0, -0.01, -0.13))
	var face := new()
	item.add_child(face)
	item.pose = away
	item.on_use = func(player: Player) -> void:
		near[0] = not near[0]
		item.verb = "Put it away" if near[0] else "Look at it"
		Hands.of(player).describe()
		Sounds.play(player, "card", Vector3(0, 1.4, 0), -14.0)
		var from := item.pose
		var to := close if near[0] else away
		item.create_tween().tween_method(func(part: float) -> void:
			item.pose = from.interpolate_with(to, part)
			item.basis = item.pose.basis, 0.0, 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	return item


func _ready() -> void:
	var size := LabFrontKit.size_of("card")
	var sheet := MeshInstance3D.new()
	sheet.mesh = LabFrontKit.picture("card")
	add_child(sheet)
	var back := MeshInstance3D.new()
	back.mesh = Blocks.box_mesh(Vector3(size.x, size.y, 0.0008), "#d8cfb4 r0.8")
	back.position.z = -0.0006
	add_child(back)
	for i: int in SecretLab.STAMPS.size():
		var mark := Label3D.new()
		mark.font = Lettering.font("bold")
		mark.font_size = 64
		mark.pixel_size = 0.0068 / 64.0
		mark.outline_size = 0
		mark.modulate = Color("a81f6b")
		mark.position = Vector3(size.x * (0.04 + i * 0.1165 + 0.052 - 0.5), size.y * (0.5 - 0.83), 0.0008)
		mark.rotation.z = [0.2, -0.12, 0.3, -0.25, 0.08, -0.3, 0.16, -0.05][i]
		add_child(mark)
		_marks.append(mark)
	Blocks.light_from_probes(self)
	var lab := SecretLab.of(self)
	if lab != null and not lab.stamped.is_connected(_on_stamped):
		lab.stamped.connect(_on_stamped)
	_show()


func _on_stamped(_id: String) -> void:
	_show()


func _show() -> void:
	var lab := SecretLab.of(self)
	var ids := SecretLab.STAMPS.keys()
	for i: int in _marks.size():
		_marks[i].text = "OK" if lab != null and lab.has_stamp(ids[i]) else ""


## How many stamps it shows, for tests.
func count() -> int:
	return _marks.filter(func(mark: Label3D) -> bool: return not mark.text.is_empty()).size()
