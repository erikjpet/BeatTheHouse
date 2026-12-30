extends RefCounted

const SINGLES := 7
const PACK_BANK := 0.64
const HATCH_MSEC := 1050
const LOAD_TICKET_MSEC := 1850


static func restock_msec(count: int) -> int:
	return HATCH_MSEC + count * LOAD_TICKET_MSEC


static func bay(glass: Rect2, slot: int) -> Rect2:
	var sealed := slot >= SINGLES
	var offset := slot - SINGLES if sealed else slot
	var top_count := 2 if sealed else 4
	var lower := offset >= top_count
	var column := offset - top_count if lower else offset
	var columns := 3 if lower and not sealed else top_count
	var bank_left := PACK_BANK if sealed else 0.0
	var bank_width := 1.0 - PACK_BANK if sealed else PACK_BANK
	var cell := glass.size * Vector2(bank_width / columns, 0.5)
	var origin := glass.position + glass.size * Vector2(bank_left, 0.0) + cell * Vector2(column, int(lower))
	var gap := glass.size * Vector2(0.0035, 0.010)
	return Rect2(origin + gap, cell - gap * 2.0)
