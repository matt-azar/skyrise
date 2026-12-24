class_name HauntedTrunk
extends HauntedAtticProp
## A trunk whose lid opens on something: "costumes", "letters", "keepsakes",
## "nest" (another trunk, and another) or "moon" (nothing but light).

const NEST := "res://game/props/generated/haunted_attic_trunk.tscn"
const LETTERS: Array[String] = ["letter_1", "letter_2", "letter_3"]
const MEDALS: Array[String] = ["For Gallantry at a Funeral.", "Second Prize, Lilies, 1888.", "For Holding One's Tongue. It is the heaviest."]

@export_enum("costumes", "letters", "keepsakes", "nest", "moon") var holds := "letters"
@export var hide := "#4a2f1c r0.7"

var is_open := false
var depth := 0

var _lid: Node3D
var _latch: Interactable
var _inside: Node3D
var _light: OmniLight3D
var _pulled := 0


func _ready() -> void:
	if depth == 0:
		remember()
	_lid = pivot(Vector3(0, 0.46, -0.27))
	var arch := PackedVector2Array([Vector2(-0.27, 0)])
	for i: int in 9:
		var angle := PI - PI * i / 8.0
		arch.append(Vector2(cos(angle) * 0.27, 0.03 + sin(angle) * 0.12))
	arch.append(Vector2(0.27, 0))
	var top := part(HauntedShapes.prism(arch, 0.94, Blocks.material(hide)), Vector3(0, 0, 0.27), _lid)
	top.rotation.y = PI / 2.0
	for x: float in [-0.46, -0.16, 0.16, 0.46]: # Straps of oak over the leather.
		var strap := part(HauntedShapes.prism(_grown(arch, 0.008), 0.045, Blocks.material("haunted_wood")), Vector3(x, 0, 0.27), _lid)
		strap.rotation.y = PI / 2.0
	rounded(Vector3(0.11, 0.09, 0.02), 0.008, Vector3(0, 0.02, 0.545), "haunted_brass", _lid)
	box(Vector3(0.9, 0.004, 0.5), Vector3(0, -0.003, 0.27), "haunted_paper_red", _lid)
	_inside = pivot(Vector3(0, 0.1, 0))
	_fill()
	_latch = handle("Open the trunk", Vector3(0.98, 0.3, 0.6), Vector3(0, 0.5, 0), func(_by: Player) -> void: set_open(not is_open))
	set_open(false, true)


static func _grown(outline: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for point: Vector2 in outline:
		out.append(Vector2(point.x * (1.0 + by * 3.0), point.y + (by if point.y > 0.01 else 0.0)))
	return out


func set_open(now: bool, at_once := false) -> void:
	is_open = now
	_inside.visible = now
	for found: Node in _inside.find_children("*", "Interactable", true, false):
		(found as Interactable).collision_layer = Interactable.LAYER if now else 0
	_latch.prompt = "Close the trunk" if now else "Open the trunk"
	# Out of the way of what is inside: only the lid closes it again.
	_latch.position = Vector3(0, 0.78, -0.36) if now else Vector3(0, 0.5, 0)
	(_latch.get_child(0) as CollisionShape3D).shape.set(&"size", Vector3(0.98, 0.5, 0.16) if now else Vector3(0.98, 0.3, 0.6))
	if _light != null:
		_light.visible = now
	if at_once:
		_lid.rotation.x = -1.75 if now else 0.0
		return
	sound("haunted_attic_lid" if now else "haunted_attic_lid_shut", Vector3(0, 0.5, 0), -8.0, 1.0 + depth * 0.18)
	create_tween().tween_property(_lid, ^"rotation:x", -1.75 if now else 0.0, 0.9 if now else 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		fact("haunted_attic_trunk")


func _fill() -> void:
	match holds:
		"costumes":
			add_to_group(HauntedFinery.GROUP)
			for i: int in 3:
				var kind: String = HauntedFinery.NAMES.keys()[i]
				var home := pivot(Vector3(-0.29 + i * 0.29, 0.14, 0), _inside)
				home.name = kind.capitalize()
				var cloth: String = ["#1a191f r0.8", "#d8cdb6 r0.85", "#121015 r0.9"][i]
				for fold: int in 3:
					rounded(Vector3(0.25 - fold * 0.012, 0.055, 0.38 - fold * 0.03), 0.024, Vector3(0, fold * 0.05, 0), cloth, home)
				if i == 0:
					lathe([Vector2(0.13, 0.008), Vector2(0.08, 0), Vector2(0.078, 0.1), Vector2(0.086, 0.15), Vector2(0, 0.151)], Vector3(0, 0.125, 0.02), "#101014 r0.3", home)
				elif i == 1:
					for k: int in 7:
						ball(0.02, Vector3(cos(k * 0.9) * 0.07, 0.14, sin(k * 0.9) * 0.07), "#e9dfc6 r0.9", home)
				handle("", Vector3(0.27, 0.3, 0.42), Vector3(0, 0.08, 0), _dress.bind(kind), home)
			finery_changed()
		"letters":
			for i: int in 3:
				var bundle := page(LETTERS[i], Vector3(-0.26 + i * 0.26, 0.2 + i * 0.004, 0.02), -8.0 + i * 9.0, false, _inside)
				bundle.scale = Vector3.ONE * 0.95
			for i: int in 14:
				var old := box(Vector3(0.2, 0.004, 0.15), Vector3(-0.3 + 0.3 * (i % 3) + sin(i * 3.0) * 0.03, 0.1 + i * 0.006, cos(i * 5.0) * 0.08), ["#d8c69c r0.9", "#c9b48a r0.9", "#e0d2b0 r0.9"][i % 3], _inside)
				old.rotation.y = sin(i * 7.0) * 0.5
			tube([Vector3(-0.38, 0.19, 0.03), Vector3(-0.3, 0.21, 0.1), Vector3(-0.2, 0.19, 0.16)], 0.004, "haunted_velvet_plum", _inside)
		"keepsakes":
			var jar := pivot(Vector3(-0.27, 0.12, 0.02), _inside)
			lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.08, 0.02), Vector2(0.08, 0.17), Vector2(0.06, 0.2), Vector2(0.062, 0.22)], Vector3.ZERO, "#cfe0dc r0.08 a0.22", jar)
			var dice := RandomNumberGenerator.new()
			dice.seed = 8
			for i: int in 46:
				var angle := dice.randf() * TAU
				var out := sqrt(dice.randf()) * 0.064
				var button := cylinder(dice.randf_range(0.009, 0.015), 0.004, Vector3(cos(angle) * out, 0.012 + dice.randf() * 0.13, sin(angle) * out), ["haunted_bone", "haunted_brass", "#1a1a1e r0.3", "#7a2a34 r0.4", "#3a5a72 r0.4"][i % 5], jar)
				button.rotation = Vector3(dice.randf_range(-0.6, 0.6), 0, dice.randf_range(-0.6, 0.6))
			remark("Take a button from the jar", Vector3(0.2, 0.28, 0.2), Vector3(0, 0.12, 0), words_for("buttons"), "haunted_attic_buttons", jar)
			var case := pivot(Vector3(0.05, 0.12, 0.02), _inside)
			rounded(Vector3(0.24, 0.03, 0.3), 0.01, Vector3(0, 0.02, 0), "haunted_velvet_plum", case)
			for i: int in 3:
				var medal := cylinder(0.028, 0.006, Vector3(-0.07 + i * 0.07, 0.04, 0.05), ["haunted_brass", "haunted_silver", "haunted_iron"][i], case)
				medal.rotation.y = i
				box(Vector3(0.026, 0.003, 0.09), Vector3(-0.07 + i * 0.07, 0.038, -0.03), ["#7a2430 r0.8", "#2c4a7a r0.8", "#1c1c20 r0.8"][i], case)
			remark("Look at the medals", Vector3(0.26, 0.1, 0.32), Vector3(0, 0.04, 0), MEDALS, "hotel_coin", case)
			var tresses := pivot(Vector3(0.32, 0.13, 0.02), _inside)
			tube([Vector3(0, 0.01, -0.13), Vector3(0.03, 0.02, -0.05), Vector3(-0.02, 0.02, 0.04), Vector3(0.02, 0.01, 0.14)], 0.016, "#3a2416 r0.6", tresses)
			remark("Look at the braid", Vector3(0.14, 0.1, 0.34), Vector3(0, 0.03, 0), ["A braid of hair, tied with black ribbon. It has been brushed today.", "It is still growing. Best to close the lid."], "", tresses)
		"nest":
			if depth < 3:
				var next := (load(NEST) as PackedScene).instantiate() as HauntedTrunk
				next.holds = "nest"
				next.depth = depth + 1
				next.hide = ["#3a2a3a r0.7", "#2a3a34 r0.7", "#5a2a24 r0.7"][depth]
				next.scale = Vector3.ONE * 0.62
				next.position = Vector3(0, 0.0, 0.02)
				next.collision_layer = 0
				_inside.add_child(next)
				next.name = "Next"
			else:
				var tiny := words("Close it.", 0.09, Vector3(0, 0.2, 0), Color("d8c69c"), "hand", _inside)
				tiny.rotation.x = -PI / 2.0
		"moon":
			_light = lamp(Vector3(0, 0.3, 0), Color("9fc4ff"), 0.9, 2.4)
			var glow := sheet(Vector2(0.9, 0.48), paint(Color("a8c8ff"), 1.6), Vector3(0, 0.02, 0), _inside)
			glow.rotation.x = -PI / 2.0
			remark("Look inside", Vector3(0.8, 0.12, 0.44), Vector3(0, 0.1, 0), ["Somebody has packed the moonlight.", "It will be wanted. There has been none outside for years."], "", _inside)


func _dress(by: Player, kind: String) -> void:
	HauntedFinery.wear(by, "" if HauntedFinery.worn(self) == kind else kind)
	sound("hotel_coat", Vector3(0, 0.5, 0), -10.0)
	if HauntedFinery.worn(self) == kind:
		Captions.say(self, {"undertaker": "It fits. It has been let out for you.", "bride": "It fits. The glass will show you.", "widow": "It fits. Condolences."}[kind])


func finery_changed() -> void:
	var now := HauntedFinery.worn(self)
	for kind: String in HauntedFinery.NAMES:
		var home := _inside.get_node(kind.capitalize()) as Node3D
		for child: Node in home.get_children():
			if child is Interactable:
				(child as Interactable).prompt = ("Take off the " if now == kind else "Put on the ") + HauntedFinery.NAMES[kind]
			else:
				(child as Node3D).visible = now != kind


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	set_open(bool(state), true)
