extends RefCounted


const PULL_TAB_DISPENSE_CHANNEL := "pull_tab_dispense"
const PULL_TAB_SCAN_CHANNEL := "pull_tab_scan"
const PULL_TAB_SCAN_MSEC := 560
const PULL_TAB_DISPENSE_STAGGER_MSEC := 185
const PULL_TAB_REVEAL_CHANNEL := "pull_tab_reveal"
const PULL_TAB_REVEAL_TOTAL_MSEC := 1020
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
