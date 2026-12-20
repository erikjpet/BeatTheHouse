extends RefCounted


const PULL_TAB_DISPENSE_CHANNEL := "pull_tab_dispense"
const PULL_TAB_SCAN_CHANNEL := "pull_tab_scan"
const PULL_TAB_SCAN_MSEC := 560
const PULL_TAB_DISPENSE_STAGGER_MSEC := 185
const PULL_TAB_REVEAL_CHANNEL := "pull_tab_reveal"
const PEEL_MSEC := 470
const ROW_STEP_MSEC := 285
const PULL_TAB_REVEAL_TOTAL_MSEC := ROW_STEP_MSEC * 2 + PEEL_MSEC
const AUTO_PEEL_MSEC := 710
const AUTO_WIN_HOLD_MSEC := 790
const PULL_TAB_COLLECT_CHANNEL := "pull_tab_collect"
const PULL_TAB_FILE_CHANNEL := "pull_tab_file"
const PULL_TAB_COLLECT_TRAY_ACTION := "pull_tab_collect_tray"
const PULL_TAB_FILE_TICKET_ACTION := "pull_tab_file_ticket"
const PULL_TAB_AUTO_OPEN_ACTION := "pull_tab_auto_open"
const DEFAULT_DEAL_COUNT := 150
const PULL_TAB_DISPENSE_DROP_START_MSEC := 155
const PULL_TAB_DISPENSE_DROP_DURATION_MSEC := 405
const PULL_TAB_IMPACT := 0.72
const PULL_TAB_MACHINE_COLUMN_COUNT := 4


static func dispense_impact_msec(event: Dictionary) -> int:
	return int(event.drop_start_msec) + roundi(float(event.drop_duration_msec) * PULL_TAB_IMPACT)


# One paper timeline drives the fold, sound and prize. A swipe can advance
# the tear, but it cannot roll a strip back over an exposed symbol.
static func peel_time(surface, view: Dictionary) -> float:
	var duration := float(surface.surface_animation_duration(PULL_TAB_REVEAL_CHANNEL))
	if duration <= 0.0 or view.get("reduce_motion", false): return 999999.0
	var elapsed := float(surface.surface_elapsed(PULL_TAB_REVEAL_CHANNEL))
	return elapsed / duration * PULL_TAB_REVEAL_TOTAL_MSEC + float(view.get("pull_tab_peel_lead", 0))


static func row_progress(time: float, row: int) -> float:
	return clampf((time - row * ROW_STEP_MSEC) / PEEL_MSEC, 0.0, 1.0)


static func win_time(ticket: Dictionary) -> int:
	var row := int(ticket.get("winning_row_index", -1))
	return row * ROW_STEP_MSEC + PEEL_MSEC if row >= 0 else PULL_TAB_REVEAL_TOTAL_MSEC
