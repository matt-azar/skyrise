class_name MoonSuitsProp
extends Prop
## Base for the suit room, the airlock and the works: tape labels, needles, lamps and models.

const SWEEP := 240.0 # Degrees from one end of a dial to the other, as in tools/floors/moon_suits.py
const ORANGE := "#d2571e r0.5"
const PANEL := "#e9ebe5 r0.5"
const SAGE := "#8fa392 r0.5"
const SAGE_DARK := "#4f6256 r0.55"
const ALUMINUM := "#b4b9bb r0.38 m0.75"
const STEEL := "#8b9194 r0.4 m0.7"
const BLACK := "#101112 r0.5"
const INK := Color("23282a")
const PALE := Color("eef0e6")
const NEAR := 9.0 # Small words are not drawn from farther away.


## A strip of embossed tape, as Pokorny puts on everything.
func tape(text: String, height: float, at: Vector3, parent: Node3D = self, material := BLACK) -> Label3D:
	var font := Lettering.font("sign")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
	box(Vector3(wide + height * 0.8, height * 1.3, 0.003), at, material, parent).visibility_range_end = NEAR
	var label := words(text, height, at + Vector3(0, 0, 0.0025), PALE, "sign", parent)
	label.visibility_range_end = NEAR
	return label


func sign_words(text: String, height: float, at: Vector3, color := INK, font := "sign", parent: Node3D = self) -> Label3D:
	var label := words(text, height, at, color, font, parent)
	label.visibility_range_end = maxf(NEAR, height * 220.0)
	return label


## The hand of a dial whose face is at `at`. `point` turns it.
func needle(at: Vector3, radius: float, title := "", parent: Node3D = self) -> Node3D:
	var hand := pivot(at + Vector3(0, 0, 0.011), parent)
	box(Vector3(radius * 0.045 + 0.001, radius * 0.95, 0.002), Vector3(0, radius * 0.33, 0), "#c22a1a r0.5", hand)
	cylinder(radius * 0.09, 0.006, Vector3.ZERO, BLACK, hand).rotation.x = PI / 2.0
	if not title.is_empty():
		sign_words(title, radius * 0.24, at + Vector3(0, -radius * 0.42, 0.0085), INK, "sign", parent)
	point(hand, 0.0)
	return hand


## Turns a needle to a share of its dial, from 0 to 1.
static func point(hand: Node3D, share: float) -> void:
	hand.rotation.z = deg_to_rad(SWEEP / 2.0 - SWEEP * clampf(share, -0.02, 1.03))


## A small round lamp. Set its color with `light_up`.
func bead(at: Vector3, radius := 0.014, parent: Node3D = self) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.emission_enabled = true
	look.roughness = 0.3
	var bulb := ball(radius, at, PANEL, parent)
	bulb.material_override = look
	light_up(look, Color("3a4a3a"), 0.1)
	return look


static func light_up(look: StandardMaterial3D, color: Color, amount := 1.8) -> void:
	look.albedo_color = color * (0.5 if amount < 0.5 else 1.0)
	look.emission = color
	look.emission_energy_multiplier = amount


## A hand wheel that faces +Z.
func wheel(at: Vector3, radius: float, material := ORANGE, parent: Node3D = self) -> Node3D:
	var hub := pivot(at, parent)
	var path: Array[Vector3] = []
	for i: int in 19:
		path.append(Vector3(sin(TAU * i / 18.0), cos(TAU * i / 18.0), 0) * radius)
	tube(path, radius * 0.13, material, hub)
	for i: int in 3:
		var spoke := box(Vector3(radius * 0.16, radius * 1.9, radius * 0.12), Vector3.ZERO, material, hub)
		spoke.rotation.z = PI * i / 3.0
	cylinder(radius * 0.2, radius * 0.5, Vector3(0, 0, -radius * 0.1), STEEL, hub).rotation.x = PI / 2.0
	return hub


func turn_to(node: Node3D, property: String, value: float, seconds := 0.3, trans := Tween.TRANS_SINE) -> Tween:
	var tween := create_tween()
	tween.tween_property(node, property, value, seconds).set_trans(trans)
	return tween


## Is the player close enough for small things to be worth moving?
func is_near(reach := 9.0) -> bool:
	var who := get_tree().get_first_node_in_group(&"player") as Node3D
	return who != null and who.global_position.distance_to(global_position) < reach


## Shut for now: it hides nothing behind it and shows no words.
static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0
