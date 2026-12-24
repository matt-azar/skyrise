class_name TvMirrors
extends Node
## Draws the true reflection for one mirror at a time: the nearest one the player
## is looking into from close by. One is made for the floor when first asked for.
##
## The camera stands where the player's eyes are on the far side of the glass,
## and its picture is cut to fit the glass exactly. It draws every other frame.

## Sent just before each picture. Things that look different in a mirror compare
## `eye` with the camera that is drawing them.
signal looked(mirror: TvMirror, eye: Vector3)
signal chosen_changed(mirror: TvMirror)

const REACH := 3.0
const WIDTH := 512
const FADE := 0.25

var chosen: TvMirror

var _all: Array[TvMirror] = []
var _view: SubViewport
var _camera: Camera3D
var _drawn := 0


static func of(from: Node) -> TvMirrors:
	var net := TvNet.of(from)
	if not net.has_meta(&"mirrors"):
		var made := TvMirrors.new()
		made.name = "Mirrors"
		net.set_meta(&"mirrors", made)
		net.add_child(made)
	return net.get_meta(&"mirrors")


func _init() -> void:
	_view = SubViewport.new()
	_view.name = "Glass"
	_view.size = Vector2i(WIDTH, WIDTH)
	_view.use_hdr_2d = true # Plain light, so the player's camera can treat it like the rest.
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.positional_shadow_atlas_size = 512
	_view.msaa_3d = Viewport.MSAA_2X
	add_child(_view)
	_camera = Camera3D.new()
	_camera.cull_mask &= ~(TvNet.OUTDOORS | TvMirror.LAYER)
	_view.add_child(_camera)


func add(mirror: TvMirror) -> void:
	_all.append(mirror)


func drop(mirror: TvMirror) -> void:
	_all.erase(mirror)
	if mirror == chosen:
		_choose(null)


## The mirror to draw for a camera, or null.
func best_for(eye: Camera3D) -> TvMirror:
	var best: TvMirror = null
	var best_away := REACH
	for mirror: TvMirror in _all:
		if not mirror.is_visible_in_tree():
			continue
		var at := mirror.to_local(eye.global_position)
		if at.z < 0.05:
			continue
		var half := mirror.size / 2.0
		var nearest := Vector3(clampf(at.x, -half.x, half.x), clampf(at.y, -half.y, half.y), 0.0)
		var away := at.distance_to(nearest)
		if away > REACH or (mirror.global_transform * nearest - eye.global_position).normalized().dot(-eye.global_basis.z) < 0.45:
			continue
		# Looking straight at one counts for more than standing nearer another.
		var off := (mirror.global_position - eye.global_position).normalized().dot(-eye.global_basis.z)
		away += (1.0 - off) * 2.0 - (0.3 if mirror == chosen else 0.0)
		if best == null or away < best_away:
			best_away = away
			best = mirror
	return best


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var wanted := best_for(eye) if eye != null and not _all.is_empty() else null
	if wanted != chosen:
		if chosen != null and chosen.live > 0.0:
			chosen.live = maxf(chosen.live - delta / FADE * 2.0, 0.0)
		else:
			_choose(wanted)
	elif chosen != null and _drawn > 1:
		chosen.live = minf(chosen.live + delta / FADE, 1.0)
	if chosen != null and Engine.get_process_frames() % 2 == 0:
		_look_from(eye.global_position)


func _choose(mirror: TvMirror) -> void:
	if chosen != null and is_instance_valid(chosen):
		chosen.live = 0.0
	chosen = mirror
	_drawn = 0
	if mirror == null:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else:
		_view.size = Vector2i(WIDTH, roundi(WIDTH * mirror.size.y / mirror.size.x)) if mirror.size.x > mirror.size.y \
				else Vector2i(roundi(WIDTH * 1.25 * mirror.size.x / mirror.size.y), roundi(WIDTH * 1.25))
		_camera.environment = _plain_environment()
		mirror.show_view(_view.get_texture())
	chosen_changed.emit(mirror)


func _look_from(eye: Vector3) -> void:
	var at := chosen.to_local(eye)
	var glass := chosen.global_transform.orthonormalized()
	# Out of the wall and into the room, from as far behind the glass as the eyes
	# are in front. The glass is the near edge, so nothing behind it is drawn.
	_camera.global_transform = Transform3D(glass.basis * Basis(Vector3.UP, PI), glass * Vector3(at.x, at.y, -at.z))
	var near := maxf(at.z, 0.05)
	var past := (near + 0.012) / near
	_camera.set_frustum(chosen.size.y * past, Vector2(at.x, -at.y) * past, near * past, 40.0)
	looked.emit(chosen, _camera.global_position)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_drawn += 1


## The room's light and sky without anything meant for the finished picture.
func _plain_environment() -> Environment:
	var world := get_viewport().find_world_3d()
	if world == null or world.environment == null:
		return null
	var plain := world.environment.duplicate() as Environment
	plain.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	plain.tonemap_exposure = 1.0
	plain.glow_enabled = false
	plain.ssao_enabled = false
	plain.ssr_enabled = false
	plain.ssil_enabled = false
	plain.sdfgi_enabled = false
	plain.volumetric_fog_enabled = false
	plain.adjustment_enabled = false
	return plain
