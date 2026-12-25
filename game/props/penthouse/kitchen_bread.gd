extends PenthouseKitchenProp
## A loaf to cut and butter to spread. The loaf is whole again next time.

const SLICES := 7
const THICK := 0.024

var left := SLICES

var _loaf: Node3D
var _knife: Node3D
var _loaf_handle: Interactable
var _butter: Interactable


func _ready() -> void:
	_loaf = pivot(Vector3(-0.16, 0.041, -0.01)) # Its heel, so that it gets shorter from the cut end.
	var bread := PenthouseLarder.model("food_cut_loaf", Vector3.ZERO, _loaf, "Loaf")
	bread.position.x = 0.8 * SLICES * THICK
	bread.scale.x = SLICES * THICK / 0.2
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
			Captions.say(self, "The butter is soft. It goes on toast."))
	keep_fresh()
	mind_visits()


func _refresh() -> void:
	var held := Hands.carried(self)
	_butter.prompt = "Butter it" if held != null and held.data.has("toasted") and not held.data.buttered else "Look at the butter"
	_loaf_handle.prompt = "Cut a slice" if left > 0 else "Look at the crumbs"


func _cut(player: Player) -> void:
	if left <= 0:
		Captions.say(self, "Only crumbs are left.")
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

