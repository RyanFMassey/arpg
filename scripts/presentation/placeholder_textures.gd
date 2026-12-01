class_name PlaceholderTextures
extends RefCounted
## Procedurally generated placeholder art. Replace with real assets later.

const SPRITE_SIZE: Vector2i = Vector2i(32, 64)
const SKIN: Color = Color(0.95, 0.78, 0.6)
const BODY: Color = Color(0.2, 0.55, 0.75)
const TRIM: Color = Color(0.1, 0.3, 0.45)
const BLADE: Color = Color(1.0, 0.6, 0.1)
const EYE: Color = Color(0.1, 0.1, 0.1)


## Upright figure that faces RIGHT, with a blade on the right so flips are visible.
static func make_player_sprite() -> ImageTexture:
	var image: Image = Image.create(SPRITE_SIZE.x, SPRITE_SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 0.0))
	_fill_ellipse(image, Vector2(16.0, 40.0), Vector2(11.0, 22.0), TRIM)
	_fill_ellipse(image, Vector2(16.0, 40.0), Vector2(9.0, 20.0), BODY)
	_fill_ellipse(image, Vector2(16.0, 13.0), Vector2(7.0, 7.0), SKIN)
	image.fill_rect(Rect2i(19, 11, 2, 2), EYE)
	image.fill_rect(Rect2i(26, 24, 3, 22), BLADE)
	return ImageTexture.create_from_image(image)


## Soft round shadow, dark in the centre fading to transparent.
static func make_blob_shadow() -> GradientTexture2D:
	var gradient: Gradient = Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.6), Color(0.0, 0.0, 0.0, 0.0)])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


static func _fill_ellipse(image: Image, center: Vector2, radii: Vector2, color: Color) -> void:
	for y: int in range(image.get_height()):
		for x: int in range(image.get_width()):
			var offset: Vector2 = (Vector2(x, y) + Vector2(0.5, 0.5) - center) / radii
			if offset.length_squared() <= 1.0:
				image.set_pixel(x, y, color)


## Two-tone checker with thin lines so camera angle and movement are readable.
static func make_grid_texture() -> ImageTexture:
	var size: int = 64
	var half: int = 32
	var image: Image = Image.create(size, size, true, Image.FORMAT_RGBA8)
	var light: Color = Color(0.40, 0.44, 0.40)
	var dark: Color = Color(0.33, 0.37, 0.33)
	var line: Color = Color(0.22, 0.25, 0.22)
	for y: int in range(size):
		for x: int in range(size):
			var color: Color = light if (x < half) == (y < half) else dark
			if x < 2 or y < 2:
				color = line
			image.set_pixel(x, y, color)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
