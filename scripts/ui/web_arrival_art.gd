extends RefCounted

# Decode a single arrival illustration at a time. The browser owns its job,
# so a cancelled ride never calls back into a later scene.
const CHUNK_BYTES := 24 * 1024
const INSTALL := """
if (typeof ImageDecoder === "function" && typeof Uint8Array.fromBase64 === "function") {
	window.BTHArrivalArt = {
		start(length, width, height, type) {
			const job = {done: false, pixels: null};
			const bytes = new Uint8Array(length);
			job.append = (offset, chunk) => {
				const part = Uint8Array.fromBase64(chunk);
				bytes.set(part, offset);
				if (offset + part.length === length) {
					delete job.append;
					this.decode(job, bytes, width, height, type);
				}
			};
			return job;
		},
		async decode(job, bytes, width, height, type) {
			let decoder, frame;
			try {
				decoder = new ImageDecoder({type, data: bytes, transfer: [bytes.buffer]});
				frame = (await decoder.decode()).image;
				if (frame.displayWidth !== width || frame.displayHeight !== height) return;
				const pixels = new Uint8Array(width * height * 4);
				await frame.copyTo(pixels, {format: "RGBA"});
				job.pixels = pixels;
			} catch (_) {
				// The regular Godot loader handles unsupported codecs.
			} finally {
				frame?.close();
				decoder?.close();
				job.done = true;
			}
		}
	};
}
"""

var _bridge: JavaScriptObject
var _job: JavaScriptObject
var _size: Vector2i
var _source: FileAccess
var _offset := 0
var _started: int
var path := ""


func _init() -> void:
	JavaScriptBridge.eval(INSTALL, true)
	_bridge = JavaScriptBridge.get_interface("BTHArrivalArt")


func begin(source: String) -> bool:
	if _bridge == null or not FileAccess.file_exists(source + ".import"):
		return false
	var config := ConfigFile.new()
	if config.load(source + ".import") != OK:
		return false
	var imported := str(config.get_value("remap", "path", ""))
	if not imported.ends_with(".ctex"):
		return false
	var file := FileAccess.open(imported, FileAccess.READ)
	# Godot 4.6 stores the PNG or WebP inside its version 1 compressed
	# texture. Only use single images at native size, without mipmaps.
	if file == null or file.get_length() < 56 or file.get_buffer(4).get_string_from_ascii() != "GST2" or file.get_32() != 1:
		return false
	_size = Vector2i(file.get_32(), file.get_32())
	file.seek(36)
	var format := file.get_32()
	if format not in [1, 2] or Vector2i(file.get_16(), file.get_16()) != _size or file.get_32() != 0:
		return false
	if file.get_32() not in [Image.FORMAT_RGB8, Image.FORMAT_RGBA8]:
		return false
	var length := file.get_32()
	if length <= 0 or file.get_position() + length != file.get_length():
		return false
	_source = file
	_offset = 0
	_job = _bridge.start(length, _size.x, _size.y, "image/webp" if format == 2 else "image/png")
	path = source
	_started = Time.get_ticks_msec()
	_append_chunk()
	return true


# Bound the cost of converting packed bytes to a string for the Web bridge.
func _append_chunk() -> void:
	var remaining := _source.get_length() - _source.get_position()
	var data := _source.get_buffer(mini(CHUNK_BYTES, remaining))
	if not data.is_empty():
		_job.append(_offset, Marshalls.raw_to_base64(data))
		_offset += data.size()
	if data.size() == remaining or data.is_empty():
		_source = null


func waiting() -> bool:
	# At very low frame rates, fall back once for the rest of this trip.
	if Time.get_ticks_msec() - _started >= 2000:
		_source = null
		return false
	if _source != null:
		var deadline := Time.get_ticks_usec() + 12000
		_append_chunk()
		while _source != null and Time.get_ticks_usec() < deadline:
			_append_chunk()
		return true
	return not _job.done


func take() -> Texture2D:
	var pixels: JavaScriptObject = _job.pixels
	_job = null
	path = ""
	if pixels == null or not JavaScriptBridge.is_js_buffer(pixels):
		_bridge = null
		return null
	var bytes := JavaScriptBridge.js_buffer_to_packed_byte_array(pixels)
	if bytes.size() != _size.x * _size.y * 4:
		_bridge = null
		return null
	var image := Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, bytes)
	return ImageTexture.create_from_image(image)
