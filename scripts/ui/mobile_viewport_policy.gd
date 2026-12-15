extends RefCounted

const DESKTOP_SIZE := Vector2i(1280, 720)


static func target_size(_window_pixels: Vector2i, _supported_platform: bool, authored_size: Vector2i = DESKTOP_SIZE) -> Vector2i:
	return authored_size


static func portrait_layout(canvas_size: Vector2) -> bool:
	return canvas_size.x > 0.0 and canvas_size.y > canvas_size.x
