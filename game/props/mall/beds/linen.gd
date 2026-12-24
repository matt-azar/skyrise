extends RefCounted
## Bedding: blankets that hang over the sides of a bed, pillows with dents in
## them, and the patterns printed on both.

const ACROSS := 44
const ALONG := 34

static var _cloths: Dictionary[String, StandardMaterial3D] = {}


## Printed cloth. Patterns: plain, stripes, dots, checks, waves, stars.
static func cloth(pattern: String, ground: String, ink: String) -> StandardMaterial3D:
	var id := pattern + ground + ink
	if _cloths.has(id):
		return _cloths[id]
	var size := 64
	var image := Image.create(size, size, true, Image.FORMAT_RGB8)
	var a := Color(ground)
	var b := Color(ink)
	for y: int in size:
		for x: int in size:
			var u := (x + 0.5) / size
			var v := (y + 0.5) / size
			var amount := 0.0
			match pattern:
				"stripes":
					amount = 1.0 if absf(u - 0.5) < 0.16 else (0.6 if absf(u - 0.1) < 0.03 or absf(u - 0.9) < 0.03 else 0.0)
				"dots":
					var p := Vector2(fposmod(u + 0.5 * floorf(v * 2.0), 1.0), fposmod(v * 2.0, 1.0))
					amount = 1.0 if ((p - Vector2.ONE * 0.5) * Vector2(1.0, 0.5)).length() < 0.13 else 0.0
				"checks":
					amount = 0.5 * float(u < 0.5) + 0.5 * float(v < 0.5)
				"waves":
					amount = 1.0 if absf(fposmod(v * 2.0 + 0.16 * sin(u * TAU), 1.0) - 0.5) < 0.13 else 0.0
				"stars":
					var p := Vector2(fposmod(u + 0.5 * floorf(v * 2.0), 1.0), fposmod(v * 2.0, 1.0)) - Vector2.ONE * 0.5
					p.y *= 0.5
					amount = 1.0 if absf(p.x) * absf(p.y) < 0.0009 and p.length() < 0.17 or p.length() < 0.045 else 0.0
				_:
					amount = 0.35 if absf(fposmod(u + v, 1.0) - 0.5) < 0.02 or absf(fposmod(u - v, 1.0) - 0.5) < 0.02 else 0.0 # Quilting.
			image.set_pixel(x, y, a.lerp(b, amount))
	image.generate_mipmaps()
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(image)
	made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	made.roughness = 0.95
	made.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.uv1_scale = Vector3(4.5, 4.5, 1.0)
	_cloths[id] = made
	return made


## A blanket over a mattress whose top is at `top`, from `head` to `foot` along
## z. `made` is smooth. A thrown one starts lower and lies in heaps. `lump`
## raises it where somebody would be.
static func blanket(wide: float, head: float, foot: float, top: float, drop: float, paint: Material, made: bool, seed_number: int, lump := 0.0) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_number
	noise.frequency = 1.0
	noise.fractal_octaves = 2
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var half := wide / 2.0 + 0.012
	for j: int in ALONG + 1:
		for i: int in ACROSS + 1:
			var s := (float(i) / ACROSS * 2.0 - 1.0) * (half + drop)
			var start := head
			if not made: # Thrown back to one side.
				start = head + 0.42 + 0.3 * sin(s * 1.5 + seed_number) + 0.12 * noise.get_noise_1d(s * 3.0)
			var t := lerpf(start, foot + drop * 0.55, float(j) / ALONG)
			var at := Vector3(s, top + 0.028, t)
			var over := absf(s) - half + 0.05
			if over > 0.0:
				at.x = signf(s) * (half - 0.05 + 0.05 * sin(minf(over / 0.05, PI / 2.0)) + 0.012 * noise.get_noise_2d(t * 5.0, 7.0) * over * 10.0 + 0.012)
				at.y -= maxf(over - 0.02, 0.0)
			var past := t - foot + 0.05
			if past > 0.0:
				at.z = foot - 0.05 + 0.05 * sin(minf(past / 0.05, PI / 2.0)) + 0.012
				at.y -= maxf(past - 0.02, 0.0)
			var flat := clampf(1.0 - maxf(over, past) / 0.1, 0.0, 1.0)
			at.y += (0.01 if made else 0.05) * noise.get_noise_2d(s * (3.0 if made else 2.6) + t, t * (2.0 if made else 3.4)) * flat + 0.004 * flat
			if not made:
				var fold := (t - start) / 0.2
				at.y += 0.085 * flat * maxf(sin(clampf(fold, 0.0, 1.0) * PI), 0.0) + 0.035 * flat * absf(noise.get_noise_2d(s * 5.0 + 9.0, t * 4.0 - s * 2.0))
			if lump > 0.0:
				at.y += lump * flat * exp(-pow((s + 0.32) / 0.2, 2.0)) * smoothstep(head - 0.1, head + 0.25, t) * smoothstep(foot, foot - 0.35, t) * (0.85 + 0.3 * sin(t * 5.0))
			tool.set_uv(Vector2(s, t) * 0.55)
			tool.add_vertex(at)
	for j: int in ALONG:
		for i: int in ACROSS:
			var a := j * (ACROSS + 1) + i
			for corner: int in [a, a + 1, a + ACROSS + 1, a + 1, a + ACROSS + 2, a + ACROSS + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()


## A pillow lying on its back, its middle at the origin. `dent` is how deep a head went.
static func pillow(size: Vector3, paint: Material, dent := 0.0, tool: SurfaceTool = null, at := Transform3D.IDENTITY) -> ArrayMesh:
	var piece := SurfaceTool.new()
	piece.begin(Mesh.PRIMITIVE_TRIANGLES)
	piece.set_material(paint)
	const N := 14
	for side: float in [1.0, -1.0]:
		var first := 0 if side > 0.0 else (N + 1) * (N + 1)
		for j: int in N + 1:
			for i: int in N + 1:
				var u := sin((float(i) / N - 0.5) * PI)
				var v := sin((float(j) / N - 0.5) * PI)
				var thick := pow(maxf((1.0 - pow(absf(u), 3.0)) * (1.0 - pow(absf(v), 3.0)), 0.0), 0.5)
				var y := side * thick * size.y / 2.0
				if side > 0.0:
					y -= dent * exp(-(u * u * 5.0 + v * v * 3.5))
				piece.set_uv(Vector2(u, v) * 0.18 + Vector2(0.5, 0.5))
				piece.add_vertex(Vector3(u * size.x / 2.0 * (1.0 - 0.07 * (1.0 - v * v)), y + size.y / 2.0, v * size.z / 2.0 * (1.0 - 0.09 * (1.0 - u * u))))
		for j: int in N:
			for i: int in N:
				var a := first + j * (N + 1) + i
				var quad: Array[int] = [a, a + 1, a + N + 1, a + 1, a + N + 2, a + N + 1]
				if side < 0.0:
					quad = [a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2]
				for corner: int in quad:
					piece.add_index(corner)
	piece.generate_normals()
	var mesh := piece.commit()
	if tool != null:
		tool.append_from(mesh, 0, at)
	return mesh
