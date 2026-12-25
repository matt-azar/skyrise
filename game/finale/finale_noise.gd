class_name FinaleNoise
## Four kinds of cloudy noise in one small block, which finale_clouds.gdshaderinc reads.
## Give it to a material as its `noise`.

static var _block: ImageTexture3D


static func block() -> ImageTexture3D:
	if _block == null:
		var dice := RandomNumberGenerator.new()
		dice.seed = 13
		var layers: Array[Image] = []
		for z: int in 32:
			var dots := PackedInt32Array()
			dots.resize(32 * 32)
			for i: int in dots.size():
				dots[i] = dice.randi()
			layers.append(Image.create_from_data(32, 32, false, Image.FORMAT_RGBA8, dots.to_byte_array()))
		_block = ImageTexture3D.new()
		_block.create(Image.FORMAT_RGBA8, 32, 32, 32, false, layers)
	return _block
