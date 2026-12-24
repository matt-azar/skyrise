class_name WhiteRoomCopier
extends Prop
## The makers' copying machine. Something put in its tray is given back as it
## was, and out of the other side comes one more that is nearly right.

const COPY := &"nearly"
const WORK_SECONDS := 2.8
const TRAY := Vector3(-0.42, 1.0, 0.06)
const OUT := Vector3(0.42, 1.0, 0.06)
const MOST_PAINTS := 80
const LARGEST := 0.34 # What does not fit is shown smaller in the tray.
const SAID: Array[String] = [
	"You look at it from every side. It is nearly that.",
	"It is right, except for something.",
	"It would do, in a room seen through a window.",
	"Somebody worked hard on this.",
]

## Paint and how far it was turned, to the paint of the copy.
static var _paints: Dictionary[Array, Material] = {}

var busy := false

var _tray: Held
var _copy: Held
var _on_tray: Node3D
var _on_out: Node3D
var _lid: Node3D
var _lamp: MeshInstance3D
var _put: Interactable
var _take: Interactable


func _ready() -> void:
	_on_tray = pivot(TRAY)
	_on_out = pivot(OUT)
	_lid = pivot(Vector3(0, 1.0, -0.2))
	rounded(Vector3(0.36, 0.34, 0.5), 0.05, Vector3(0, 0.2, 0.2), WhiteRoomKit.PALE, _lid)
	for i: int in 5:
		box(Vector3(0.2, 0.008, 0.004), Vector3(0, 0.12 + i * 0.022, 0.452), WhiteRoomKit.DARK, _lid)
	_lamp = part(_bulb("#2a3b33 r0.4"), Vector3(0, 0.29, 0.45), _lid)
	words("ONE MORE", 0.032, Vector3(0, 0.085, 0.454), WhiteRoomKit.INK, "sign", _lid).visibility_range_end = 7.0
	_put = handle("", Vector3(0.42, 0.42, 0.44), TRAY + Vector3(0, 0.16, 0), _use_tray)
	_put.name = "Tray"
	_take = handle("Take the copy", Vector3(0.42, 0.42, 0.44), OUT + Vector3(0, 0.16, 0), func(player: Player) -> void:
		if _copy != null:
			var item := _copy
			_copy = null
			_lift_out(item)
			Hands.of(player).take(item)
			_name())
	_take.name = "Copy"
	_name()


func _process(_delta: float) -> void:
	if not busy:
		_name()


func _name() -> void:
	_take.enabled = _copy != null and not busy
	if _copy != null:
		_take.prompt = "Take " + _copy.title.left(1).to_lower() + _copy.title.substr(1)
	if _tray != null:
		_put.prompt = "Take back " + WhiteRoomKit.one(_tray.title)
	else:
		var held := Hands.carried(self)
		_put.prompt = "Copy " + WhiteRoomKit.one(held.title) if held != null else "Look in the tray"
	_put.enabled = not busy


func _use_tray(player: Player) -> void:
	if busy:
		return
	if _tray != null:
		var item := _tray
		_tray = null
		_lift_out(item)
		Hands.of(player).take(item)
		_name()
		return
	var given := Hands.of(player).give()
	if given == null:
		Captions.say(self, "An empty tray. Put something in it, and there will be nearly two.", 4.0)
		return
	_tray = given
	_lay(given, _on_tray)
	_work()


func _work() -> void:
	busy = true
	_name()
	if _copy != null: # Nobody came for the last one.
		_copy.queue_free()
		_copy = null
	_lamp.mesh = _bulb("#8ff0b4 g2")
	sound("white_room_behind_copy", Vector3(0, 1.2, 0), -6.0)
	var shake := create_tween()
	for i: int in 12:
		shake.tween_property(_lid, "rotation:z", 0.012 * (1 if i % 2 == 0 else -1), WORK_SECONDS / 13.0)
	shake.tween_property(_lid, "rotation:z", 0.0, WORK_SECONDS / 13.0)
	await shake.finished
	if _tray != null:
		_copy = nearly(_tray)
		_lay(_copy, _on_out)
		fact("white_room_copied")
	_lamp.mesh = _bulb("#2a3b33 r0.4")
	busy = false
	_name()


func _lay(item: Held, on: Node3D) -> void:
	on.add_child(item)
	var longest := maxf(item.size.x, maxf(item.size.y, item.size.z))
	item.transform = Transform3D(Basis.from_scale(Vector3.ONE * minf(1.0, LARGEST / maxf(longest, 0.01))), Vector3.ZERO)
	Blocks.light_from_probes(item)


func _lift_out(item: Held) -> void:
	if item.get_parent() != null:
		item.get_parent().remove_child(item)
	item.transform = Transform3D.IDENTITY


## A new thing that looks nearly like `item`. Only shapes and paint are copied:
## what the thing knows and does stays with it.
static func nearly(item: Held) -> Held:
	var wrong := absi(hash(item.title + String(item.id)))
	var stretch: Vector3 = [Vector3(1.22, 1.22, 1.22), Vector3(0.78, 0.78, 0.78), Vector3(1.0, 1.35, 1.0), Vector3(1.3, 0.8, 1.0)][wrong % 4]
	if item.size.x > 0.4 or item.size.y > 0.4 or item.size.z > 0.4: # Large things only shrink.
		stretch = Vector3.ONE * 0.75
	var copy := Held.new(COPY, _nearly_called(item.title), (item.size * stretch).clamp(Vector3.ONE * 0.01, Vector3.ONE * 0.6))
	var turn: float = [0.09, 0.45, 0.6, -0.12][wrong / 4 % 4]
	if _paints.size() > MOST_PAINTS:
		_paints.clear()
	var whole := Node3D.new()
	whole.scale = stretch
	copy.add_child(whole)
	_copy_shapes(item, item, whole, turn)
	copy.pose = item.pose
	copy.mass = item.mass
	copy.verb = "Look closely"
	copy.on_use = func(player: Player) -> void:
		var looked := int(Facts.value("white_room_looked", 0))
		Facts.put("white_room_looked", looked + 1)
		Captions.say(player, SAID[looked % SAID.size()], 3.5)
	return copy


static func _copy_shapes(node: Node, item: Held, to: Node3D, turn: float) -> void:
	for child: Node in node.get_children():
		if child is Node3D and not (child as Node3D).visible:
			continue
		var shape := child as MeshInstance3D
		if shape != null and shape.mesh != null:
			var made := MeshInstance3D.new()
			made.mesh = shape.mesh
			made.transform = _from(item, shape)
			for i: int in shape.mesh.get_surface_count():
				var paint := shape.material_override if shape.material_override != null else shape.get_surface_override_material(i)
				if paint == null:
					paint = shape.mesh.surface_get_material(i)
				made.set_surface_override_material(i, _repaint(paint, turn))
			to.add_child(made)
		var label := child as Label3D
		if label != null and not label.text.is_empty():
			var lettered := Label3D.new()
			for key: StringName in [&"font", &"font_size", &"pixel_size", &"modulate", &"outline_size", &"width", &"autowrap_mode", &"horizontal_alignment", &"vertical_alignment", &"offset", &"double_sided"]:
				lettered.set(key, label.get(key))
			lettered.text = _misspell(label.text)
			lettered.transform = _from(item, label)
			to.add_child(lettered)
		_copy_shapes(child, item, to, turn)


static func _from(item: Held, shape: Node3D) -> Transform3D:
	var at := shape.transform
	var above := shape.get_parent()
	while above != item and above != null:
		if above is Node3D:
			at = (above as Node3D).transform * at
		above = above.get_parent()
	return at


## The same paint, a little off. A page drawn while the game runs belongs to the
## first thing, so its copy is blank.
static func _repaint(paint: Material, turn: float) -> Material:
	if paint == null:
		return Blocks.material(WhiteRoomKit.PALE)
	var key := [paint, turn]
	if _paints.has(key):
		return _paints[key]
	var plain := paint as BaseMaterial3D
	var made: Material = Blocks.material(WhiteRoomKit.PAPER)
	if plain != null and not _is_drawn(plain.albedo_texture) and not _is_drawn(plain.emission_texture):
		var copy := plain.duplicate() as BaseMaterial3D
		var old := copy.albedo_color
		var hue := fposmod(old.h + turn, 1.0)
		copy.albedo_color = Color.from_hsv(hue, clampf(old.s * 0.9 + (0.25 if copy.albedo_texture != null else 0.05), 0.0, 1.0), clampf(old.v * 0.95 + 0.03, 0.0, 1.0), old.a)
		if copy.emission_enabled:
			copy.emission = Color.from_hsv(fposmod(copy.emission.h + turn, 1.0), copy.emission.s, copy.emission.v)
		made = copy
	_paints[key] = made
	return made


static func _is_drawn(picture: Texture2D) -> bool:
	return picture is ViewportTexture


static func _nearly_called(title: String) -> String:
	if title.begins_with("Nearly "):
		return "Nearly " + title.left(1).to_lower() + title.substr(1)
	return "Nearly " + WhiteRoomKit.one(title)


## Two letters change places.
static func _misspell(text: String) -> String:
	if text.length() < 4:
		return text
	return text[0] + text[2] + text[1] + text.substr(3)


func _bulb(paint: String) -> Mesh:
	return Shapes.sphere(Vector3(0.026, 0.026, 0.014), Blocks.material(paint), 12)
