extends PenthouseKitchenProp
## A loaf to cut and butter to spread. The loaf is whole again next time.

const SLICES := 7
const THICK := 0.024

var left := SLICES

var _loaf: MeshInstance3D
var _knife: Node3D
var _loaf_handle: Interactable
var _butter: Interactable


func _ready() -> void:
	_loaf = show_mesh(PenthouseLarder.cached("loaf", _loaf_mesh), Vector3(-0.16, 0.041, -0.01))
	_knife = pivot(Vector3(0.05, 0.043, 0.085))
	_knife.rotation.y = 1.45
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.022, 0.016, 0.11), 0.006, "#2a1a10 r0.4"), Vector3(0, 0.008, 0.1)],
		[PenthouseLarder.slab(Vector3(0.03, 0.002, 0.2), 0.0008, PenthouseLarder.SILVER), Vector3(0, 0.008, -0.055)]]), Vector3.ZERO, _knife)
	_loaf_handle = handle("Cut a slice", Vector3(0.24, 0.14, 0.15), Vector3(-0.09, 0.1, -0.01), _cut)
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.17, 0.01, 0.11), 0.004, PenthouseLarder.CHINA), Vector3(0, 0.005, 0)],
		[PenthouseLarder.slab(Vector3(0.1, 0.034, 0.055), 0.004, "#f0d676 r0.35"), Vector3(-0.012, 0.027, 0)],
		[PenthouseLarder.slab(Vector3(0.014, 0.002, 0.13), 0.0008, PenthouseLarder.SILVER), PenthouseLarder.tilted(Vector3(0, 0.3, 0), Vector3(0.06, 0.012, 0))]]), Vector3(0.36, 0, 0.02))
	_butter = handle("", Vector3(0.18, 0.09, 0.13), Vector3(0.36, 0.045, 0.02), func(player: Player) -> void:
		var held := Hands.of(player).item
		if held != null and held.data.has("toasted") and not held.data.buttered and int(held.data.bites) == 4:
			var toasted := float(held.data.toasted)
			Hands.of(player).discard()
			Hands.of(player).take(PenthouseLarder.bread(toasted, true))
			sound("penthouse_kitchen_butter", _butter.position, -12.0)
		else:
			Captions.say(self, "Soft enough to spread. It wants toast."))
	keep_fresh()
	mind_visits()


func _refresh() -> void:
	var held := Hands.carried(self)
	_butter.prompt = "Butter it" if held != null and held.data.has("toasted") and not held.data.buttered else "Look at the butter"
	_loaf_handle.prompt = "Cut a slice" if left > 0 else "Look at the crumbs"


func _cut(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "Only crumbs. There will be more.")
		return
	left -= 1
	sound("penthouse_kitchen_cut", _loaf_handle.position, -10.0, randf_range(0.95, 1.05))
	var saw := create_tween()
	for i: int in 2:
		saw.tween_property(_knife, "position:z", 0.115, 0.09)
		saw.tween_property(_knife, "position:z", 0.085, 0.09)
	_loaf.scale.x = maxf(left * THICK / (SLICES * THICK), 0.001)
	_loaf.visible = left > 0
	Hands.of(player).take(PenthouseLarder.bread(0.0, false))


func _left_alone() -> void:
	left = SLICES
	_loaf.scale.x = 1.0
	_loaf.show()


## The loaf lies along +X from its heel, with the cut end last.
static func _loaf_mesh() -> Mesh:
	var parts: Array = []
	var long := SLICES * THICK
	var along := Basis(Vector3.UP, PI / 2.0)
	parts.append([Shapes.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.05, 0.03), Vector2(0.056, 0.06), Vector2(0.052, 0.085), Vector2(0.036, 0.1), Vector2(0.012, 0.106), Vector2(-0.012, 0.106), Vector2(-0.036, 0.1), Vector2(-0.052, 0.085), Vector2(-0.056, 0.06), Vector2(-0.05, 0.03)]), long, Blocks.material("#a8692c r0.75")), Transform3D(along, Vector3(long / 2.0, 0, 0))])
	parts.append([Shapes.prism(PackedVector2Array([Vector2(-0.041, 0.004), Vector2(0.041, 0.004), Vector2(0.046, 0.032), Vector2(0.051, 0.06), Vector2(0.047, 0.081), Vector2(0.033, 0.094), Vector2(-0.033, 0.094), Vector2(-0.047, 0.081), Vector2(-0.051, 0.06), Vector2(-0.046, 0.032)]), 0.002, Blocks.material("#f0e0b8 r0.95")), Transform3D(along, Vector3(long + 0.0005, 0, 0))])
	parts.append([PenthouseLarder.orb(Vector3(0.05, 0.1, 0.108), "#a8692c r0.75", 16), Vector3(0.002, 0.052, 0)])
	for i: int in 3:
		parts.append([PenthouseLarder.slab(Vector3(0.008, 0.006, 0.07), 0.003, "#dcb070 r0.9"), PenthouseLarder.tilted(Vector3(0, 0.5, 0), Vector3(0.03 + i * 0.045, 0.105, 0))])
	return PenthouseLarder.gather(parts)
