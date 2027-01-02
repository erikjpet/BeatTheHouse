extends RefCounted

const LIMB_BITS := 26
const LIMB_BASE := 1 << LIMB_BITS
const LIMB_MASK := LIMB_BASE - 1
const INF_BITS := 0x7ff0000000000000
const FRACTION_MASK := 0x000fffffffffffff
const HIDDEN_BIT := 0x0010000000000000
const EXACT_INTEGER_LIMIT := 9007199254740992
const DIGIT_LIMIT := 768
const CACHE_LIMIT := 4096
const PARSE_FRAME_BUDGET_USEC := 6000
const PARSE_CHECK_INTERVAL := 256
const NUMBER_PREFIX := "~bth-json-number:"
const ZERO_PREFIX := "~bth-json-negative-zero:"


static func parse_in_steps(text: String, frame_boundary: Signal, split_key := "") -> Dictionary:
	var staged := not frame_boundary.is_null()
	var frame_started := Time.get_ticks_usec() if staged else 0
	var original_checked := false
	var context := {"powers": [PackedInt64Array([1])], "cache": {}}
	var replacements: Dictionary = {}
	var occupied: Dictionary = {}
	var edits := _NumberEdits.new()
	var index := 0
	var next_id := 0
	var text_length := text.length()
	# Large staged loads can parse a dictionary of rooms one member at
	# a time. Only split a unique, unescaped key in compact JSON.
	var opening := -1
	var depth := 0
	var cuts := PackedInt32Array()
	if staged and not split_key.is_empty() and text_length > 256 * 1024 and text.begins_with("{") and not text.contains("\\"):
		var key := JSON.stringify(split_key)
		var at := text.find(key + ":{")
		if at >= 0 and text.count(key) == 1:
			opening = at + key.length() + 1
	var next_check := 0 if staged else text_length + 1
	while index < text_length:
		if index >= next_check:
			next_check = index + PARSE_CHECK_INTERVAL
			if Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
				await frame_boundary
				frame_started = Time.get_ticks_usec()
		var code := text.unicode_at(index)
		if code == 0:
			break # Preserve the native parser's terminator behavior.
		if code == 34:
			# Quoted keys, story text and the packed save contain no number
			# tokens. Only an escape before the next quote needs a closer look.
			var quote := text.find('"', index + 1)
			if quote >= 0 and text.unicode_at(quote - 1) != 92:
				index = quote + 1
				# A separator following a string cannot end a room object.
				if index < text_length:
					var separator := text.unicode_at(index)
					if separator == 58 or separator == 44: # : or ,
						index += 1
				continue
			index += 1
			while index < text_length:
				if index >= next_check:
					next_check = index + PARSE_CHECK_INTERVAL
					if Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
						await frame_boundary
						frame_started = Time.get_ticks_usec()
				var quoted := text.unicode_at(index)
				index += 1
				if quoted == 92:
					index += 1
				elif quoted == 34:
					break
			continue
		if code != 45 and (code < 48 or code > 57):
			# The native parser still checks literal spelling.
			if code == 116 or code == 110 or code == 102: # true, null, false
				index += 5 if code == 102 else 4
				continue
			if opening >= 0:
				if code == 123 or code == 91: # { or [
					if index == opening and depth == 1:
						cuts.append(index + 1)
					depth += 1
				elif code == 125 or code == 93: # } or ]
					depth -= 1
					if depth == 1 and not cuts.is_empty():
						if code == 125:
							cuts.append(index + 1)
						else:
							cuts.clear()
						opening = -1
				elif code == 44 and depth == 2 and not cuts.is_empty() and text[index - 1] == "}":
					cuts.append(index + 1)
			index += 1
			continue
		var end := index + 1
		var has_exponent := false
		var next := 0
		while end < text_length:
			next = text.unicode_at(end)
			if next < 48 or next > 57:
				if next == 69 or next == 101: # E or e
					has_exponent = true
				elif next != 43 and next != 45 and next != 46: # +, - or .
					break
			if end >= next_check:
				next_check = end + PARSE_CHECK_INTERVAL
				if Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
					await frame_boundary
					frame_started = Time.get_ticks_usec()
			end += 1
		# A plain decimal this short always fits _number's exact coefficient
		# and scale limits, so it would keep the native value unchanged.
		if end - index <= 15 and not has_exponent:
			# A comma after a number cannot separate two room objects.
			index = end + 1 if next == 44 else end
			continue
		var token := text.substr(index, end - index)
		# Cache the quoted marker per spelling. Null means the native
		# parser already has the exact bits.
		var corrected: Variant = null
		if context.cache.has(token):
			corrected = context.cache[token]
		else:
			var approximate := token.to_float()
			var exact := _number(token, approximate, context, has_exponent)
			if _bits(exact) != _bits(approximate):
				corrected = exact
			elif context.cache.size() < CACHE_LIMIT:
				context.cache[token] = null
			if staged and Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
				await frame_boundary
				frame_started = Time.get_ticks_usec()
		if corrected != null:
			# _number only corrects complete decimal spellings. Between value
			# delimiters a quoted marker has the same grammar as that number.
			# Check the original first if it could be a key or collide with text.
			var check_strings := replacements.is_empty() and (text.contains(NUMBER_PREFIX) or text.contains("\\"))
			if not original_checked and (check_strings or index == 0 or end == text_length \
					or text[index - 1] not in "[:," or text[end] not in ",]}"):
				var original := JSON.new()
				var error := original.parse(text)
				if error != OK:
					return {"error": error, "data": null}
				original_checked = true
				if check_strings:
					occupied = _occupied_number_strings(original.data)
				if staged and Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
					await frame_boundary
					frame_started = Time.get_ticks_usec()
			var quoted: String
			if corrected is String:
				quoted = corrected
			else:
				var marker := NUMBER_PREFIX + str(next_id) + "~"
				while occupied.has(marker):
					next_id += 1
					marker = NUMBER_PREFIX + str(next_id) + "~"
				next_id += 1
				replacements[marker] = corrected
				quoted = JSON.stringify(marker)
				if context.cache.size() < CACHE_LIMIT:
					context.cache[token] = quoted
			edits.add(index, end, quoted)
		index = end
	context.clear()
	occupied.clear()
	var split := opening < 0 and cuts.size() > 2 and not original_checked
	var root := text
	if split:
		root = edits.slice(text, 0, cuts[0]) + edits.slice(text, cuts[-1] - 1, text_length)
	elif not replacements.is_empty():
		root = edits.slice(text, 0, text_length)
	if staged and Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
		await frame_boundary
		frame_started = Time.get_ticks_usec()
	var parsed := JSON.new()
	var parse_error := parsed.parse(root)
	root = ""
	if parse_error != OK:
		return {"error": parse_error, "data": null}
	var result: Variant = parsed.data
	if not replacements.is_empty():
		if staged and Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
			await frame_boundary
			frame_started = Time.get_ticks_usec()
		if typeof(result) == TYPE_STRING and replacements.has(result):
			result = replacements[result]
		else:
			_restore_numbers(result, replacements)
	if split:
		# Keep JSON depth and order. Correct each room while it is still
		# separate so the frame budget includes that walk.
		var prefix := "{" + JSON.stringify(split_key) + ":{"
		if result is not Dictionary or result.get(split_key) is not Dictionary:
			return {"error": ERR_PARSE_ERROR, "data": null}
		var rooms: Dictionary = result[split_key]
		for i in range(1, cuts.size()):
			if Time.get_ticks_usec() - frame_started >= PARSE_FRAME_BUDGET_USEC:
				await frame_boundary
				frame_started = Time.get_ticks_usec()
			var member := edits.slice(text, cuts[i - 1], cuts[i] - 1)
			var part := JSON.new()
			parse_error = part.parse(prefix + member + "}}")
			if parse_error != OK:
				return {"error": parse_error, "data": null}
			var room: Dictionary = part.data[split_key]
			if not replacements.is_empty():
				_restore_numbers(room, replacements)
			rooms.merge(room, true)
	return {"error": OK, "data": result}


# Room boundaries never cut through a number. Keep offsets into the
# original text so each parse only builds the fragment it needs.
class _NumberEdits:
	var starts := PackedInt32Array()
	var ends := PackedInt32Array()
	var markers := PackedStringArray()

	func add(start: int, end: int, marker: String) -> void:
		starts.append(start)
		ends.append(end)
		markers.append(marker)

	func slice(text: String, start: int, end: int) -> String:
		var i := starts.bsearch(start)
		if i == starts.size() or starts[i] >= end:
			return text.substr(start, end - start)
		var pieces := PackedStringArray()
		while i < starts.size() and starts[i] < end:
			pieces.append(text.substr(start, starts[i] - start))
			pieces.append(markers[i])
			start = ends[i]
			i += 1
		pieces.append(text.substr(start, end - start))
		return "".join(pieces)


static func stringify_utf8(value: Variant, byte_limit: int, scan_thread: Thread = null) -> PackedByteArray:
	# A forced desktop save owns the encoded tree. Check it while JSON
	# reads it, then return the worker to the file validator. Bound the
	# first pass until we know the serialized length.
	const FIRST_PASS := 65536
	var pending := [value]
	var scanning := scan_thread != null and OS.get_processor_count() > 2 \
		and scan_thread.start(scan_for_negative_zero.bind(pending, FIRST_PASS)) == OK
	var original := JSON.stringify(value, "", true, true)
	var source := original.to_utf8_buffer()
	var found := scanning and bool(scan_thread.wait_to_finish())
	var remaining := original.length() + 1 - (FIRST_PASS if scanning else 0)
	if source.size() > byte_limit or (not found and not scan_for_negative_zero(pending, remaining)):
		return source
	source.clear()
	return _stringify_with_negative_zero(value, original).to_utf8_buffer()


static func _stringify_with_negative_zero(value: Variant, original: String) -> String:
	var occupied: Dictionary = {}
	var offset := 0
	while offset < original.length():
		var found := original.find(ZERO_PREFIX, offset)
		if found < 0:
			break
		var start := found + ZERO_PREFIX.length()
		var end := start
		while end < original.length() and _digit(original.unicode_at(end)):
			end += 1
		if end > start and end - start <= 8 and end < original.length() and original[end] == "~":
			occupied[original.substr(start, end - start)] = true
		offset = maxi(end, start)
	var marker_id := 0
	while occupied.has(str(marker_id)):
		marker_id += 1
	var marker := ZERO_PREFIX + str(marker_id) + "~"
	var pending: Array = []
	var count := [0]
	var projected: Variant = _zero_shell(value, marker, count, pending)
	var visited := 0
	while not pending.is_empty():
		visited += 1
		if visited > original.length():
			return "" # Cyclic/non-DTO input cannot cause an unbounded walk.
		var frame: Array = pending.pop_back()
		var source: Variant = frame[0]
		var target: Variant = frame[1]
		if typeof(source) == TYPE_DICTIONARY:
			for key in source:
				target[key] = _zero_shell(source[key], marker, count, pending)
		else:
			target.resize(source.size())
			for item in range(source.size()):
				target[item] = _zero_shell(source[item], marker, count, pending)
	var encoded := JSON.stringify(projected, "", true, true)
	var quoted := JSON.stringify(marker)
	# A changing unsupported object's stringification must not overwrite data.
	if original.contains(quoted) or encoded.count(quoted) != count[0]:
		return ""
	return encoded.replace(quoted, "-0.0")


static func _occupied_number_strings(value: Variant) -> Dictionary:
	var occupied: Dictionary = {}
	var pending: Array = [value]
	while not pending.is_empty():
		var item: Variant = pending.pop_back()
		if item is String:
			if item.begins_with(NUMBER_PREFIX):
				occupied[item] = true
		elif item is Dictionary:
			pending.append_array(item.values())
		elif item is Array:
			pending.append_array(item)
	return occupied


static func _restore_numbers(value: Variant, replacements: Dictionary) -> void:
	if value is not Dictionary and value is not Array:
		return
	var pending: Array = [value]
	while not pending.is_empty():
		var item: Variant = pending.pop_back()
		for key in (item.size() if item is Array else item):
			var child: Variant = item[key]
			if child is String and replacements.has(child):
				item[key] = replacements[child]
			elif child is Dictionary or child is Array:
				pending.append(child)


# Leaves the unvisited values in place so a Web save can resume next frame.
static func scan_for_negative_zero(pending: Array, max_nodes: int) -> bool:
	for _index in range(max_nodes):
		if pending.is_empty():
			return false
		var item: Variant = pending.pop_back()
		if item is float:
			if item == 0.0 and _bits(item) < 0:
				return true
		elif item is Dictionary:
			pending.append_array(item.values())
		elif item is Array:
			pending.append_array(item)
		elif item is PackedFloat32Array or item is PackedFloat64Array:
			for child in item:
				pending.append(child)
	return false


static func _zero_shell(value: Variant, marker: String, count: Array, pending: Array) -> Variant:
	if typeof(value) == TYPE_FLOAT and value == 0.0 and _bits(value) < 0:
		count[0] += 1
		return marker
	if typeof(value) == TYPE_DICTIONARY:
		var result: Dictionary = {}
		pending.append([value, result])
		return result
	if typeof(value) in [TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY]:
		var result: Array = []
		pending.append([value, result])
		return result
	return value


static func _exact_coefficient(digits: String) -> bool:
	# The native parser cuts off after 18 digits, including leading zeros.
	if digits.length() > 18:
		return false
	var coefficient := digits.to_int()
	var shift := 0
	while (coefficient >> shift) > EXACT_INTEGER_LIMIT:
		shift += 1
	return (coefficient & ((1 << shift) - 1)) == 0


static func _number(token: String, approximate: float, context: Dictionary, has_exponent: bool) -> float:
	var length := token.length()
	var negative := token.begins_with("-")
	var start := 1 if negative else 0
	# Without an exponent, a coefficient of at most 18 digits also fits
	# the native decimal scale. Leave syntax validation to the JSON parser.
	if not has_exponent and length <= 20 and _exact_coefficient(token.substr(start).replace(".", "")):
		return approximate
	var index := start
	if index >= length or not _digit(token.unicode_at(index)):
		return approximate # Native extended spellings retain their old semantics.
	if token[index] == "0":
		index += 1
		if index < length and _digit(token.unicode_at(index)):
			return approximate
	else:
		while index < length and _digit(token.unicode_at(index)):
			index += 1
	var integer_end := index
	var fraction_start := index
	if index < length and token[index] == ".":
		index += 1
		fraction_start = index
		while index < length and _digit(token.unicode_at(index)):
			index += 1
		if index == fraction_start:
			return approximate
	var mantissa_end := index
	var fractional_digits := index - fraction_start if fraction_start > integer_end else 0
	var decimal_exponent := 0
	if index < length and token[index] in "eE":
		index += 1
		var exponent_negative := index < length and token[index] == "-"
		if index < length and token[index] in "+-":
			index += 1
		var exponent_start := index
		while index < length and _digit(token.unicode_at(index)):
			decimal_exponent = mini(decimal_exponent * 10 + token.unicode_at(index) - 48, length + 4096)
			index += 1
		if index == exponent_start:
			return approximate
		if exponent_negative:
			decimal_exponent = -decimal_exponent
	if index != length:
		return approximate
	var raw_digits := token.substr(start, integer_end - start)
	if fraction_start > integer_end:
		raw_digits += token.substr(fraction_start, mantissa_end - fraction_start)
	var raw_exponent := decimal_exponent - fractional_digits
	if has_exponent and absi(raw_exponent) <= 22 and _exact_coefficient(raw_digits):
		return approximate
	var first := 0
	while first < raw_digits.length() and raw_digits[first] == "0":
		first += 1
	if first == raw_digits.length():
		return _float_bits(0, negative)
	var last := raw_digits.length()
	while raw_digits[last - 1] == "0":
		last -= 1
	var exponent := raw_exponent + raw_digits.length() - last
	var digits := raw_digits.substr(first, last - first)
	var order := digits.length() - 1 + exponent
	if order > 308:
		return _float_bits(INF_BITS, negative)
	if order < -324:
		return _float_bits(0, negative)
	var sticky := digits.length() > DIGIT_LIMIT
	if sticky:
		exponent += digits.length() - DIGIT_LIMIT
		digits = digits.substr(0, DIGIT_LIMIT)
	var numerator := _from_digits(digits)
	var denominator := PackedInt64Array([1])
	if exponent >= 0:
		numerator = _multiply(numerator, _power5(exponent, context))
	else:
		denominator = _power5(-exponent, context)
	var ratio := {"n": numerator, "d": denominator, "e": exponent, "sticky": sticky}
	var candidate := 0 if is_nan(approximate) else (_bits(absf(approximate)) & 0x7fffffffffffffff)
	candidate = mini(candidate, INF_BITS)
	for _attempt in range(4):
		if candidate > 0:
			var lower := _compare_upper(ratio, candidate - 1)
			if lower < 0 or (lower == 0 and (candidate & 1) != 0):
				candidate -= 1
				continue
		if candidate < INF_BITS:
			var upper := _compare_upper(ratio, candidate)
			if upper > 0 or (upper == 0 and (candidate & 1) != 0):
				candidate += 1
				continue
		return _float_bits(candidate, negative)
	var low := 0
	var high := INF_BITS
	while low < high:
		@warning_ignore("integer_division")
		var middle := low + (high - low) / 2
		var compared := _compare_upper(ratio, middle)
		if compared > 0 or (compared == 0 and (middle & 1) != 0):
			low = middle + 1
		else:
			high = middle
	return _float_bits(low, negative)


static func _compare_upper(ratio: Dictionary, bits: int) -> int:
	var field := bits >> 52
	var mantissa := (bits & FRACTION_MASK) | (HIDDEN_BIT if field > 0 else 0)
	var binary_exponent := field - 1076 if field > 0 else -1075
	var right := _multiply(_from_int(2 * mantissa + 1), ratio.d)
	var left: PackedInt64Array = ratio.n
	var delta := binary_exponent - int(ratio.e)
	if delta >= 0:
		right = _shift(right, delta)
	else:
		left = _shift(left, -delta)
	var compared := _compare(left, right)
	return 1 if compared == 0 and bool(ratio.sticky) else compared


static func _power5(exponent: int, context: Dictionary) -> PackedInt64Array:
	var powers: Array = context.powers
	while powers.size() <= exponent:
		powers.append(_small(powers[-1], 5))
	return powers[exponent]


static func _from_int(value: int) -> PackedInt64Array:
	var result := PackedInt64Array()
	while value > 0:
		result.append(value & LIMB_MASK)
		value >>= LIMB_BITS
	if result.is_empty():
		result.append(0)
	return result


static func _from_digits(digits: String) -> PackedInt64Array:
	# The coefficient contains only digits. Even 18 nines fit in an int.
	if digits.length() <= 18:
		return _from_int(digits.to_int())
	var result := PackedInt64Array([0])
	for index in range(digits.length()):
		result = _small(result, 10, digits.unicode_at(index) - 48)
	return result


static func _small(value: PackedInt64Array, factor: int, carry: int = 0) -> PackedInt64Array:
	var result := PackedInt64Array()
	for limb in value:
		var product := limb * factor + carry
		result.append(product & LIMB_MASK)
		carry = product >> LIMB_BITS
	if carry > 0:
		result.append(carry)
	return result


static func _multiply(left: PackedInt64Array, right: PackedInt64Array) -> PackedInt64Array:
	var result := PackedInt64Array()
	result.resize(left.size() + right.size())
	for a in range(left.size()):
		var carry := 0
		for b in range(right.size()):
			var product := result[a + b] + left[a] * right[b] + carry
			result[a + b] = product & LIMB_MASK
			carry = product >> LIMB_BITS
		result[a + right.size()] = carry
	while result.size() > 1 and result[-1] == 0:
		result.resize(result.size() - 1)
	return result


static func _shift(value: PackedInt64Array, bits: int) -> PackedInt64Array:
	@warning_ignore("integer_division")
	var whole := bits / LIMB_BITS
	var part := bits % LIMB_BITS
	var result := PackedInt64Array()
	result.resize(value.size() + whole + 1)
	var carry := 0
	for index in range(value.size()):
		var shifted := (value[index] << part) | carry
		result[index + whole] = shifted & LIMB_MASK
		carry = shifted >> LIMB_BITS
	result[value.size() + whole] = carry
	while result.size() > 1 and result[-1] == 0:
		result.resize(result.size() - 1)
	return result


static func _compare(left: PackedInt64Array, right: PackedInt64Array) -> int:
	if left.size() != right.size():
		return -1 if left.size() < right.size() else 1
	for index in range(left.size() - 1, -1, -1):
		if left[index] != right[index]:
			return -1 if left[index] < right[index] else 1
	return 0


static func _digit(code: int) -> bool:
	return code >= 48 and code <= 57


static func _bits(value: float) -> int:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.decode_s64(0)


static func _float_bits(bits: int, negative: bool) -> float:
	var bytes := PackedByteArray()
	bytes.resize(8)
	bytes.encode_s64(0, bits)
	if negative:
		bytes[7] |= 128
	return bytes.decode_double(0)
