class_name RunState
extends RefCounted

# State, signals and public commands stay on the run. Domain rules take it as an argument.
const Alcohol := preload("res://scripts/core/run/alcohol.gd")
const CasinoFinance := preload("res://scripts/core/run/casino_finance.gd")
const CasinoFloor := preload("res://scripts/core/run/casino_floor.gd")
const CasinoRewards := preload("res://scripts/core/run/casino_rewards.gd")
const CasinoShowdown := preload("res://scripts/core/run/casino_showdown.gd")
const DebtLedger := preload("res://scripts/core/run/debt_ledger.gd")
const HomeManagement := preload("res://scripts/core/run/home_management.gd")
const MusicArrangement := preload("res://scripts/core/run/music_arrangement.gd")
const NumbersDesk := preload("res://scripts/core/run/numbers_desk.gd")
const PoliceEncounter := preload("res://scripts/core/run/police_encounter.gd")
const RoomMembership := preload("res://scripts/core/run/room_membership.gd")
const RoomStorage := preload("res://scripts/core/run/room_storage.gd")
const RunPersistence := preload("res://scripts/core/run/run_persistence.gd")
const SaveNormalization := preload("res://scripts/core/run/save_normalization.gd")
const ScenarioFinalizer := preload("res://scripts/core/run/scenario_finalizer.gd")
const ScenarioSession := preload("res://scripts/core/run/scenario_session.gd")
const SecurityPressure := preload("res://scripts/core/run/security_pressure.gd")
const TicketPiles := preload("res://scripts/core/run/ticket_piles.gd")
const TownGeneration := preload("res://scripts/core/run/town_generation.gd")
const TravelRoutes := preload("res://scripts/core/run/travel_routes.gd")
const TurnTransaction := preload("res://scripts/core/run/turn_transaction.gd")
const WorldSequences := preload("res://scripts/core/run/world_sequences.gd")

const JsonCoerceScript := preload("res://scripts/core/json_coerce.gd")
const RunMoneyFlowArchiveScript := preload("res://scripts/core/run_money_flow_archive.gd")
const INACTIVE_STORAGE_PROJECTION_BUDGET := 4 * 1024 * 1024
const INACTIVE_CASINO_STORAGE_PREFIX := "casino-room::"
const RunStateSchemaScript := preload("res://scripts/core/run_state_schema.gd")
const BarPoolWager := preload("res://scripts/core/bar_pool_wager.gd")
const ScratchTicketWallet := preload("res://scripts/core/scratch_ticket_wallet.gd")
const CrewRunFacadeScript := preload("res://scripts/core/crew_run_facade.gd")
const GrandCasinoRunFacadeScript := preload("res://scripts/core/grand_casino_run_facade.gd")
const CrapsRulesScript := preload("res://scripts/games/craps/craps_rules.gd")
const DeliveryRunFacadeScript := preload("res://scripts/core/delivery_run_facade.gd")


signal heat_changed(applied_amount: int, level: int, cue_id: String, context: Dictionary)
signal money_changed(revision: int)
signal money_delta_applied(currency: String, amount: int)

const GrandCasinoShowdownModelScript := preload("res://scripts/core/grand_casino_showdown_model.gd")
const CrewDeliveryScheduleScript := preload("res://scripts/core/crew_delivery_schedule.gd")
const CREW_PACKAGE_OFFER_COOLDOWN_MINUTES := 360
const CREW_REPUTATION_MAX := 100
const CREW_PACKAGE_SUCCESS_REPUTATION := 25

const GrandCasinoDuelModelScript := preload("res://scripts/core/grand_casino_duel_model.gd")
const CageEconomyModelScript := preload("res://scripts/core/cage_economy_model.gd")
const ScenarioEngineScript := preload("res://scripts/core/scenario_engine.gd")
const ScenarioSequenceRuntimeScript := preload("res://scripts/core/scenario_sequence_runtime.gd")
const ScenarioSequenceSchemaScript := preload("res://scripts/core/scenario_sequence_schema.gd")
const PlayerTextScript := preload("res://scripts/ui/player_text.gd")
const CrewWorldSequenceAdapterScript := preload("res://scripts/core/crew_world_sequence_adapter.gd")
const WorldSequencePackageCatalogScript := preload("res://scripts/core/world_sequence_package_catalog.gd")
const RoomPresentationPublicationScript := preload("res://scripts/core/room_presentation_publication.gd")
const TownStateScript := preload("res://scripts/core/town_state.gd")
const CrewStateModelScript := preload("res://scripts/core/crew_state_model.gd")
const CrewRecruitmentModelScript := preload("res://scripts/core/crew_recruitment_model.gd")
const CrewPlayModelScript := preload("res://scripts/core/crew_play_model.gd")
const CrewHeistModelScript := preload("res://scripts/core/crew_heist_model.gd")
const CrewTurnModelScript := preload("res://scripts/core/crew_turn_model.gd")
const DeliveryRunModelScript := preload("res://scripts/core/delivery_run_model.gd")
const CrewPokerModelScript := preload("res://scripts/core/crew_poker_model.gd")
const NumbersModelScript := preload("res://scripts/core/numbers_model.gd")
const CharacterChainModelScript := preload("res://scripts/core/character_chain_model.gd")
const CharacterOfferModelScript := preload("res://scripts/core/character_offer_model.gd")
const BlackjackActionAuthorityScript := preload("res://scripts/core/blackjack_action_authority.gd")
const GameRitualRuntimeScript := preload("res://scripts/core/game_ritual_runtime.gd")

const ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1 := "ENV06_6B_SEMANTIC_RESTORE_EQUIVALENCE_V1"
const SCENARIO_UNCONSUMED_DYNAMIC_INTERACTION_SOURCES := [
	"numbers_state.venue_status",
	"numbers_state.silas_presence",
	"active_delivery_run.handoff_pending_node_id",
	"event_ids",
]
const SCENARIO_DERIVED_NONCAUSAL_ENVIRONMENT_FIELDS := [
	"scenario_sequence_projection",
	"scenario_sequence_lifecycle_errors",
	"scenario_layout_context",
	"scenario_layout_audit",
	"scenario_render_snapshot",
	"scenario_live_producer_projection",
	"scenario_restore_pending_trusted_rebuild",
	"_scratch_scalper_legacy_rejection_errors",
]

const DEFAULT_BANKROLL := 100
const LOCAL_RISK_DECAY_BY_DISTANCE := {
	"same": 0,
	"near": 12,
	"local": 35,
	"far": 85,
	"remote": 95,
}
const LOCAL_HEAT_RETURN_DECAY_PERCENT := 10
const BAR_BOTTLE_DROP_CUE := "bar_bottle_drop"
const LOCAL_RISK_TURN_DECAY_INTERVAL := 2
const ALCOHOL_MAX := 100
const DRUNK_TIME_SCALE_MIN := 0.33
const DRUNK_TIME_SCALE_EXPONENT := 1.63
const DRUNK_ABSORPTION_INTERVAL_MSEC := 3000
const DRUNK_ABSORPTION_INITIAL_POINTS := 4
const DRUNK_ABSORPTION_POINTS_PER_INTERVAL := 4
const DRUNK_ABSORPTION_STACK_GRACE_MSEC := 250
const SIMULATION_ACTION_MSEC := DRUNK_ABSORPTION_INTERVAL_MSEC
const BASELINE_LUCK_MIN := -20
const BASELINE_LUCK_MAX := 20
const EFFECTIVE_LUCK_MIN := -8
const EFFECTIVE_LUCK_MAX := 8
const DRUNK_TURN_DECAY := 2
const DRUNK_TRAVEL_DECAY_BY_DISTANCE := {
	"same": 0,
	"near": 6,
	"local": 11,
	"far": 23,
	"remote": 32,
}
const RUN_STATUS_ACTIVE := "active"
const RUN_STATUS_DISTRESSED := "distressed"
const RUN_STATUS_FAILED := "failed"
const RUN_STATUS_ENDED := "ended"
const TUTORIAL_HEAT_CEILING := 99
const TUTORIAL_HEAT_INTERVENTION_LEVEL := 75
const TUTORIAL_DRUNK_COFFEE_THRESHOLD := 33
const TUTORIAL_DRUNK_COFFEE_ITEM_ID := "thermos_black_coffee"
const TUTORIAL_DRUNK_COFFEE_PENDING_FLAG := "tutorial_drunk_coffee_interventions_pending"
const FAILURE_NONE := ""
const FAILURE_BANKROLL_ZERO := "bankroll_zero"
const FAILURE_STRANDED := "stranded"
const FAILURE_POLICE_CAPTURE := "police_capture"
const FAILURE_CASINO_TAKEN_OUT_BACK := "casino_taken_out_back"
const FAILURE_ABANDONED := "abandoned"
const BANKROLL_ZERO_FAILURE_MESSAGE := "You are out of money. The room stops pretending it knows you."
const STRANDED_FAILURE_MESSAGE := "No stake, ride, sale, lender, or miracle remains. The night folds."
const POLICE_CAPTURE_FAILURE_MESSAGE := "Blue lights flood the room; cuffs find you first."
const CASINO_TAKEN_OUT_BACK_FAILURE_MESSAGE := "The casino walks you out back. The neon stays inside."
const ABANDONED_FAILURE_MESSAGE := "You leave the table before the table leaves you."
const GRAND_CASINO_ARCHETYPE_ID := "grand_casino"
const GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID := "grand_casino_high_limit"
const GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID := "grand_casino_back_room"
const GRAND_CASINO_CAGE_ARCHETYPE_ID := "grand_casino_cage"
const GRAND_CASINO_ARCHETYPE_IDS := [
	GRAND_CASINO_ARCHETYPE_ID,
	GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID,
	GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID,
	GRAND_CASINO_CAGE_ARCHETYPE_ID,
]
const GRAND_CASINO_TABLE_GAME_IDS := ["blackjack", "baccarat", "roulette", "craps"]
const GRAND_CASINO_CHIP_GAME_IDS := ["blackjack", "baccarat", "roulette", "craps", "video_poker", "pull_tabs", "bar_dice"]
const GRAND_CASINO_INVITATION_EVENT_ID := "grand_casino_invite"
const TIER_TWO_LOCATION_SPAWN_FLAG := "tier_two_casino_spawns_enabled"
const TIER_TWO_LOCATION_SPAWN_REASON_FLAG := "tier_two_casino_spawn_reason"
const TIER_TWO_LOCATION_SPAWN_VISITS_FLAG := "tier_two_casino_spawn_visit_ids"
const TIER_TWO_UNDERGROUND_SOURCE_ID := "small_underground_casino"
const TIER_TWO_REQUIRED_TIER_ONE_CASINO_VISITS := 2
const GRAND_CASINO_INVITATION_TABLE_WIN_THRESHOLD := 300
const GRAND_CASINO_INVITATION_TABLE_WIN_FLAG := "grand_casino_invite_table_win_spawned"
const GRAND_CASINO_OBJECTIVE_ID := "grand_casino_demo_bankroll"
const GRAND_CASINO_SHOWDOWN_EVENT_ID := "the_house_calls"
const GRAND_CASINO_ROURKE_TRAVEL_LOCK_MESSAGE := "Rourke is waiting. Settle this before leaving the Grand Casino."
const GRAND_CASINO_HIGH_ROLLER_EVENT_ID := "high_roller_cashout"
const GRAND_CASINO_STATE_PRE := "pre-grand"
const GRAND_CASINO_STATE_INCOMPLETE := "grand-incomplete"
const GRAND_CASINO_STATE_HIGH_ROLLER_READY := "high-roller-ready"
const GRAND_CASINO_STATE_SHOWDOWN_PENDING := "showdown-pending"
const GRAND_CASINO_STATE_SHOWDOWN_ACTIVE := "showdown-active"
const GRAND_CASINO_STATE_VICTORY := "victory"
const GRAND_CASINO_STATE_FAILURE := "failure"
const GRAND_CASINO_SHOWDOWN_ROUTE := "pit_boss_showdown"
const CREW_HEIST_ROUTE := "crew_heist"
const TERMINAL_VICTORY_ROUTE_DEFINITIONS := [
	{"runtime_id": GRAND_CASINO_HIGH_ROLLER_EVENT_ID, "profile_id": "players_card_cashout", "career_label": "Players Card Cashout", "report_outcome_key": "players_card"},
	{"runtime_id": GRAND_CASINO_SHOWDOWN_ROUTE, "profile_id": "showdown", "career_label": "Rourke Showdown", "report_outcome_key": "showdown_survived"},
	{"runtime_id": CREW_HEIST_ROUTE, "profile_id": CREW_HEIST_ROUTE, "career_label": "Crew Heist", "report_outcome_prefix": "heist_"},
]
const TERMINAL_REPORT_ROUTE_ALIASES := {"tutorial_bronze_card": "players_card"}
const GRAND_CASINO_SHOWDOWN_STEP_WALK := "walk"
const GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN := "pat_down"
const GRAND_CASINO_SHOWDOWN_STEP_INTERROGATION := "interrogation"
const GRAND_CASINO_SHOWDOWN_STEP_DUEL := "duel"
const GRAND_CASINO_SHOWDOWN_STEP_LEGACY_CHECK := "legacy_phase_4"
const GRAND_CASINO_SHOWDOWN_STEP_PRESSURE := "pressure_choice"
const GRAND_CASINO_PLAYERS_CARD_TIER_NONE := "none"
const GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE := "bronze"
const GRAND_CASINO_PLAYERS_CARD_TIER_SILVER := "silver"
const GRAND_CASINO_PLAYERS_CARD_TIER_GOLD := "gold"
const GRAND_CASINO_PLAYERS_CARD_TIERS := [
	GRAND_CASINO_PLAYERS_CARD_TIER_NONE,
	GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE,
	GRAND_CASINO_PLAYERS_CARD_TIER_SILVER,
	GRAND_CASINO_PLAYERS_CARD_TIER_GOLD,
]
const GRAND_CASINO_LINDA_SPEAKER := {
	"role": "staff",
	"name": "Linda",
	"mood": "warm",
	"behavior": "keeping the count",
	"silhouette": "vest",
	"hair_color": "#2a1824",
	"jacket_color": "#234052",
}
const GRAND_CASINO_LINDA_TIER_DIALOGUES := {
	GRAND_CASINO_PLAYERS_CARD_TIER_BRONZE: "linda_bronze_tier",
	GRAND_CASINO_PLAYERS_CARD_TIER_SILVER: "linda_silver_tier",
}
const GRAND_CASINO_STAFF_ROTATION_CHANCE_PERCENT := 50
const GRAND_CASINO_STAFF_ROLE_IDS := ["blackjack", "baccarat", "roulette", "bartender"]
const GRAND_CASINO_STAFF_DEFAULT_ROSTERS := {
	"blackjack": [
		{"id": "mara", "name": "Mara", "style_id": "mara"},
		{"id": "lee", "name": "Lee", "style_id": "lena"},
		{"id": "june", "name": "June", "style_id": "june"},
	],
	"baccarat": [
		{"id": "sable", "name": "Sable", "style_id": "sable"},
		{"id": "noor", "name": "Noor", "style_id": "dot"},
		{"id": "camille", "name": "Camille", "style_id": "iris"},
	],
	"roulette": [
		{"id": "vega", "name": "Vega", "style_id": "vince"},
		{"id": "rook", "name": "Rook", "style_id": "marco"},
		{"id": "sal", "name": "Sal", "style_id": "sal"},
	],
	"bartender": [
		{"id": "rafi", "name": "Rafi", "style_id": "rafi"},
		{"id": "nora", "name": "Nora", "style_id": "nell"},
		{"id": "cal", "name": "Cal", "style_id": "mara"},
	],
}
const GRAND_CASINO_MEMORY_DEFAULT_LINES := {
	"pending_review": "Linda has your prior review slip waiting at the Cage.",
	"showdown_pressure": "The floor remembers Rourke's interest in you.",
	"cheat_evidence": "The dealers remember the move that put your hands on watch.",
	"high_heat": "The staff remember how hot your last visit became.",
	"returning": "A floor attendant recognizes you before you reach the felt.",
}
const GRAND_CASINO_HIGH_ROLLER_DEFAULT_SUCCESS_MESSAGE := "Linda issues the Gold Players Card and lets you leave with your winnings."
const GRAND_CASINO_ACT_TWO_SEAM_MESSAGE := "The Gold card opens doors beyond this city."
const ROURKE_MOVE_EVALUATION_ACTIONS := 3
const ROURKE_OFF_FLOOR_ACTIONS := 4
const ROURKE_HEAT_DECAY_PERCENT := 80
const ROURKE_INERTIA_HEAT_MARGIN := 2
const ROURKE_ESCORT_CHANCE_PERCENT := 12
const RIVAL_CHEATER_MIN_COUNT := 1
const RIVAL_CHEATER_MAX_COUNT := 3
const ROURKE_ROOM_PATH := [
	GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID,
	GRAND_CASINO_ARCHETYPE_ID,
	GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID,
]
const RIVAL_CHEATER_ROOMS := [
	GRAND_CASINO_ARCHETYPE_ID,
	GRAND_CASINO_HIGH_LIMIT_ARCHETYPE_ID,
]
const TERMINAL_SCORE_VICTORY_MULTIPLIER := 3
const HEAT_COOLDOWN_ACTIONS_FLAG := "heat_cooldown_actions"
const HEAT_COOLDOWN_PER_ACTION_FLAG := "heat_cooldown_per_action"
const ITEM_DEFINITIONS_PATH := "res://data/items/items.json"
const AVAILABILITY_AVAILABLE := "available"
const AVAILABILITY_TRANSIENT_BLOCKED := "transient_blocked"
const AVAILABILITY_CATEGORICAL_UNAVAILABLE := "categorically_unavailable"
const EVENT_CADENCE_GLOBAL_GAP_ACTIONS := 6
const EVENT_CADENCE_BREATHER_ACTIONS := 1
const EVENT_CADENCE_VISIT_EVENT_CHANCE_PERCENT := 45
const MAX_ENVIRONMENT_HISTORY_ENTRIES := 256
const MAX_STORY_LOG_ENTRIES := 240
const MAX_HEAT_HISTORY_ENTRIES := 480
const MAX_PENDING_TRIGGERED_EVENTS := 64
const MAX_PENDING_BAG_MARKERS := 32
const MAX_ATM_INTEREST_NOTIFICATIONS := 32
const HEAT_HISTORY_COMPACT_TARGET := 360
const STORY_SEEN_TYPE_FLAG_PREFIX := "_story_seen:"
const STORY_SEEN_EVENT_FLAG_PREFIX := "_story_seen_event:"
const STORY_SEEN_OBJECTIVE_FLAG_PREFIX := "_story_seen_objective:"
const REAL_SECONDS_PER_GAME_HOUR := 40.0
const GAME_CLOCK_START_MINUTE := 12 * 60
const ACTION_CLOCK_MINUTES := 8
const CLOSING_TIME_DEFAULT_GRACE_ACTIONS := 1
const CLOSING_TIME_PHASE_GRACE := "grace"
const CLOSING_TIME_PHASE_FORCED_TRAVEL := "forced_travel"
const HOME_SELECTION_RANDOM := "random"
const HOME_TENURE_RENT := "rent"
const HOME_TENURE_STAY := "stay"
const HOME_SLEEP_MIN_HOURS := 4
const HOME_SLEEP_MAX_HOURS := 8
const HOME_SLEEP_HEAT_RECOVERY_PER_HOUR := 2
const HOME_SLEEP_DRUNK_RECOVERY_PER_HOUR := 10
const CREW_LENDER_ID := "the_crew"
const BLACKJACK_BACKOFF_HEAT := 90
const BLACKJACK_BACKOFF_SCOPE := "blackjack_location"
const CREW_MAX_LOAN_LOCATIONS := 3
const LENDER_REPAY_HEAT_REDUCTION := 3
const SALS_PAWN_COUNTER_ID := "sals_pawn_counter"
const PAWN_SHOP_ARCHETYPE_ID := "pawn_shop"
const PULL_TAB_PILE_ITEM_ID := "pile_of_pull_tabs"
const SCRATCH_TICKET_PILE_ITEM_ID := "pile_of_scratch_tickets"
const PORTABLE_TICKET_KINDS := ["pull_tabs", "scratch_tickets"]
const PORTABLE_TICKET_ITEM_IDS := {
	"pull_tabs": PULL_TAB_PILE_ITEM_ID,
	"scratch_tickets": SCRATCH_TICKET_PILE_ITEM_ID,
}
const PORTABLE_TICKET_PLAYER_FIELDS := {
	"pull_tabs": ["tray_stack", "ticket_stack", "winner_pile", "loser_pile", "loser_archive_count"],
	"scratch_tickets": ["active_ticket", "tray_stack", "pending_queue", "winner_pile", "loser_pile", "loser_archive_count", "pending_penalty", "penalty_shields_remaining", "last_settled_ticket", "last_settled_pile", "last_file_id", "file_started_msec", "last_sweep_id", "last_sweep_section", "sweep_started_msec"],
}
const PORTABLE_PULL_TAB_LOSER_RECEIPT_LIMIT := 10
const PORTABLE_SCRATCH_TICKET_LOSER_RECEIPT_LIMIT := 5
const PORTABLE_PULL_TAB_RECEIPT_FIELDS := [
	"id", "deal_id", "deal_index", "ticket_number", "ticket_number_value", "serial", "form", "display_name",
	"palette", "price", "payout", "tainted", "fake", "tab_detector_heat",
	"xray_target_consumed", "burned_payout", "pile_depth_index", "origin_key", "origin_name",
	"origin_environment_id", "origin_world_node_id", "origin_archetype_id",
]
const PORTABLE_SCRATCH_RECEIPT_FIELDS := [
	"id", "type_id", "size_id", "display_name", "price", "payout", "outcome_id",
	"copy_id", "edition", "serial", "collection", "series", "foil", "paid", "source", "source_bag_instance_id", "source_vendor_key",
	"misprint", "foil_base_prize", "redeemed_by", "redeemed_cash", "redeemed_gold", "redemption_fee",
	"fortune_tier", "face", "palette", "result_ready", "settled",
	"discarded_unfinished", "mask_compacted", "origin_key", "origin_name",
	"origin_environment_id", "origin_world_node_id", "origin_archetype_id",
]

var seed_text: String = ""
var seed_value: int = 1
var rng_seed: int = 1
var rng_state: int = 1
var challenge_config: Dictionary = {}
var _money_revision := 0
var _money_change_batch_depth := 0
var _money_change_batch_dirty := false
var _bankroll: int = DEFAULT_BANKROLL
var bankroll: int:
	get: return _bankroll
	set(value):
		if _bankroll == value:
			return
		var applied_delta := value - _bankroll
		_bankroll = value
		_mark_money_changed()
		money_delta_applied.emit("cash", applied_delta)
var _crew_run_facade: RefCounted = CrewRunFacadeScript.new()
var _grand_casino_run_facade: RefCounted = GrandCasinoRunFacadeScript.new()
var _delivery_run_facade: RefCounted = DeliveryRunFacadeScript.new()
var grand_casino_chips: int:
	get: return _grand_casino_run_facade.chips
	set(value):
		if _grand_casino_run_facade.chips == value:
			return
		var applied_delta: int = value - _grand_casino_run_facade.chips
		_grand_casino_run_facade.chips = value
		_mark_money_changed()
		money_delta_applied.emit("chips", applied_delta)
var economic_state: String = "stable"
var inventory: Array = []
var portable_ticket_piles: Dictionary = {}
var active_item_id: String = ""
var debt: Array = []
var sals_forfeited_item_ids: Array = []
var suspicion: Dictionary = {}
var _earned_baseline_luck: int = 0
var baseline_luck: int:
	get:
		return clampi(_earned_baseline_luck + _carried_collection_baseline_luck(), BASELINE_LUCK_MIN, BASELINE_LUCK_MAX)
var drunk_level: int = 0
var alcoholic_level: int = 0
var pending_drunk_absorption: Array = []
var drunk_distortion_suppression_turns: int = 0
var _room_presentation_publication: RefCounted = null
var _room_event_membership_pending_context: Dictionary = {}
var _inactive_storage_projections: Dictionary = {}
var _inactive_storage_projection_bytes := 0
var current_environment: Dictionary = {}:
	set(value):
		current_environment = value
		_room_presentation_publication = null
var world_map: Dictionary = {}
var scenario_recent_by_archetype: Dictionary = {}
var environment_situation_cycles_by_node: Dictionary = {}
var grand_casino_room_states: Dictionary:
	get: return _grand_casino_run_facade.room_states
	set(value): _grand_casino_run_facade.room_states = value
var grand_casino_staffing: Dictionary:
	get: return _grand_casino_run_facade.staffing
	set(value): _grand_casino_run_facade.staffing = value
var rourke_current_room: String:
	get: return _grand_casino_run_facade.rourke_current_room
	set(value): _grand_casino_run_facade.rourke_current_room = value
var rourke_current_spot: String:
	get: return _grand_casino_run_facade.rourke_current_spot
	set(value): _grand_casino_run_facade.rourke_current_spot = value
var rourke_facing: String:
	get: return _grand_casino_run_facade.rourke_facing
	set(value): _grand_casino_run_facade.rourke_facing = value
var rourke_actions_until_move: int:
	get: return _grand_casino_run_facade.rourke_actions_until_move
	set(value): _grand_casino_run_facade.rourke_actions_until_move = value
var rourke_off_floor_actions: int:
	get: return _grand_casino_run_facade.rourke_off_floor_actions
	set(value): _grand_casino_run_facade.rourke_off_floor_actions = value
var rourke_floor_action_index: int:
	get: return _grand_casino_run_facade.rourke_floor_action_index
	set(value): _grand_casino_run_facade.rourke_floor_action_index = value
var linda_cage_state: Dictionary:
	get: return _grand_casino_run_facade.linda_cage_state
	set(value): _grand_casino_run_facade.linda_cage_state = value
var grand_casino_room_heat_accumulators: Dictionary:
	get: return _grand_casino_run_facade.room_heat_accumulators
	set(value): _grand_casino_run_facade.room_heat_accumulators = value
var rival_cheaters: Array:
	get: return _grand_casino_run_facade.rival_cheaters
	set(value): _grand_casino_run_facade.rival_cheaters = value
var rival_cheater_day: int:
	get: return _grand_casino_run_facade.rival_cheater_day
	set(value): _grand_casino_run_facade.rival_cheater_day = value
var rourke_escort_state: Dictionary:
	get: return _grand_casino_run_facade.rourke_escort_state
	set(value): _grand_casino_run_facade.rourke_escort_state = value
var pending_triggered_events: Array = []
var pending_bags: Array = []
var active_triggered_event: Dictionary = {}
var event_cadence: Dictionary = {}
var event_cadence_rng_create_call_count := 0
var event_cadence_rng_save_call_count := 0
var music_arrangement_state: Dictionary = {}
var music_tempo_state: Dictionary = {}
var music_choreography_state: Dictionary = {}
var environment_history: Array = []
var environment_history_archive_count: int = 0
var travel_journey_receipt: Dictionary = {}
var unlocked_travel: Array = []
var narrative_flags: Dictionary = {}
var crystal_ball_memory: Dictionary = {}
var ticket_exchange_cache: Dictionary = {}
var broken_wrapper_seals: Dictionary = {}
var story_flags: Dictionary = {}
var story_log: Array = []
var story_log_archive_count: int = 0
var story_money_archive: Dictionary = {}
var crew_trust_by_member: Dictionary:
	get: return _crew_run_facade.trust_by_member
	set(value): _crew_run_facade.trust_by_member = value
var crew_grievance_ledger: Array:
	get: return _crew_run_facade.grievance_ledger
	set(value): _crew_run_facade.grievance_ledger = value
var crew_jobs: Dictionary:
	get: return _crew_run_facade.jobs
	set(value): _crew_run_facade.jobs = value
var crew_grievance_sequence: int:
	get: return _crew_run_facade.grievance_sequence
	set(value): _crew_run_facade.grievance_sequence = value
var crew_job_sequence: int:
	get: return _crew_run_facade.job_sequence
	set(value): _crew_run_facade.job_sequence = value
var _crew_job_host_capability: RefCounted:
	get: return _crew_run_facade.job_host_capability
	set(value): _crew_run_facade.job_host_capability = value
var _crew_recruitment_host_capability: RefCounted:
	get: return _crew_run_facade.recruitment_host_capability
	set(value): _crew_run_facade.recruitment_host_capability = value
var _world1_host_capability: RefCounted = RefCounted.new()
var _crew_heist_host_capability: RefCounted:
	get: return _crew_run_facade.heist_host_capability
	set(value): _crew_run_facade.heist_host_capability = value
var _crew_heist_private_capsule:
	get: return _crew_run_facade.heist_private_capsule
	set(value): _crew_run_facade.heist_private_capsule = value
var _crew_heist_private_fingerprint:
	get: return _crew_run_facade.heist_private_fingerprint
	set(value): _crew_run_facade.heist_private_fingerprint = value
var _crew_private_authority_id:
	get: return _crew_run_facade.private_authority_id
	set(value): _crew_run_facade.private_authority_id = value
var active_delivery_run: Dictionary:
	get: return _delivery_run_facade.active_run
	set(value): _delivery_run_facade.active_run = value
var crew_pattern_memory: Dictionary:
	get: return _crew_run_facade.pattern_memory
	set(value): _crew_run_facade.pattern_memory = value
var scenario_host_transaction_ledger: Dictionary = {}
var crew_match_marks: Dictionary:
	get: return _crew_run_facade.match_marks
	set(value): _crew_run_facade.match_marks = value
var crew_contraband_stash: Array:
	get: return _crew_run_facade.contraband_stash
	set(value): _crew_run_facade.contraband_stash = value
var crew_recruitment_encounters: Dictionary:
	get: return _crew_run_facade.recruitment_encounters
	set(value): _crew_run_facade.recruitment_encounters = value
var crew_play_state: Dictionary:
	get: return _crew_run_facade.play_state
	set(value): _crew_run_facade.play_state = value
var crew_heist_state: Dictionary:
	get: return _crew_run_facade.heist_state
	set(value): _crew_run_facade.heist_state = value
var numbers_state: NumbersModel
var _numbers_host_capability: RefCounted
var heat_history: Array = []
var town_state: TownState
var simulation_msec: int = 0
# Keep UI time separate from turn progression.
var surface_clock_checkpoint_msec: int = -1
var game_clock_minutes: int = GAME_CLOCK_START_MINUTE
var grand_casino_atm_interest_boundary_index: int:
	get: return _grand_casino_run_facade.atm_interest_boundary_index
	set(value): _grand_casino_run_facade.atm_interest_boundary_index = value
var grand_casino_atm_interest_notifications: Array:
	get: return _grand_casino_run_facade.atm_interest_notifications
	set(value): _grand_casino_run_facade.atm_interest_notifications = value
var closing_time_state: Dictionary = {}
var act_index: int = 0
var home_state: Dictionary = {}
var run_status: String = RUN_STATUS_ACTIVE
var run_failure_reason: String = FAILURE_NONE
var run_failure_message: String = ""
var run_spending_score: int = 0
var defer_next_bankroll_zero_failure: bool = false
var _item_effects_by_id: Dictionary = {}
var _item_effects_loaded: bool = false
var _item_definitions_by_id: Dictionary = {}
var _item_definitions_loaded: bool = false
var _item_effect_total_cache: Dictionary = {}
var _item_effect_bundle_cache: Dictionary = {}
var _owned_item_lookup_cache: Dictionary = {}
var _owned_item_lookup_cache_valid := false
var _inventory_presentation_revision: int = 0
var _scenario_sequence_definition_cache: Dictionary = {}
var _turn_transaction_test_failure_stage: String = ""
var _owned_turn_publication_depth := 0
var _owned_turn_publication_pending := false


const TURN_TRANSACTION_SCALAR_FIELDS := [
	"_room_presentation_publication",
	"seed_text", "seed_value", "rng_seed", "rng_state", "bankroll",
	"grand_casino_chips", "economic_state", "active_item_id", "_earned_baseline_luck",
	"drunk_level", "alcoholic_level", "drunk_distortion_suppression_turns",
	"rourke_current_room", "rourke_current_spot", "rourke_facing",
	"rourke_actions_until_move", "rourke_off_floor_actions",
	"rourke_floor_action_index", "rival_cheater_day",
	"event_cadence_rng_create_call_count", "event_cadence_rng_save_call_count",
	"environment_history_archive_count", "story_log_archive_count",
	"crew_grievance_sequence", "crew_job_sequence", "simulation_msec", "surface_clock_checkpoint_msec",
	"game_clock_minutes", "grand_casino_atm_interest_boundary_index", "act_index",
	"run_status", "run_failure_reason", "run_failure_message",
	"run_spending_score", "defer_next_bankroll_zero_failure",
	"_crew_private_authority_id", "_crew_heist_private_capsule",
	"_crew_heist_private_fingerprint",
	"_item_effects_loaded", "_item_definitions_loaded",
	"_owned_item_lookup_cache_valid", "_turn_transaction_test_failure_stage",
]
const TURN_TRANSACTION_COLLECTION_FIELDS := [
	"crystal_ball_memory",
	"challenge_config", "inventory", "portable_ticket_piles", "debt",
	"sals_forfeited_item_ids", "suspicion", "pending_drunk_absorption",
	"current_environment", "world_map", "scenario_recent_by_archetype", "environment_situation_cycles_by_node",
	"grand_casino_room_states", "grand_casino_staffing", "linda_cage_state",
	"grand_casino_room_heat_accumulators", "rival_cheaters",
	"rourke_escort_state", "pending_triggered_events", "pending_bags",
	"active_triggered_event", "event_cadence", "music_arrangement_state",
	"music_tempo_state", "music_choreography_state", "environment_history",
	"travel_journey_receipt",
	"unlocked_travel", "narrative_flags", "story_flags", "story_log", "story_money_archive",
	"crew_trust_by_member", "crew_grievance_ledger", "crew_jobs",
	"active_delivery_run", "crew_pattern_memory",
	"scenario_host_transaction_ledger", "crew_match_marks",
	"crew_contraband_stash", "crew_recruitment_encounters", "crew_play_state", "crew_heist_state",
	"heat_history", "grand_casino_atm_interest_notifications",
	"closing_time_state", "home_state", "_item_effects_by_id",
	"_item_definitions_by_id", "_item_effect_total_cache", "_item_effect_bundle_cache",
	"_owned_item_lookup_cache", "_scenario_sequence_definition_cache",
	"world_sequence_registrations", "_world_sequence_definition_cache",
]
const TURN_TRANSACTION_SHALLOW_CACHE_FIELDS := [
	"_item_effects_by_id", "_item_definitions_by_id", "_item_effect_total_cache",
	"_item_effect_bundle_cache", "_owned_item_lookup_cache", "_scenario_sequence_definition_cache",
]
const TURN_TRANSACTION_APPEND_ONLY_HISTORY_FIELDS := [
	"environment_history", "story_log", "heat_history",
	"grand_casino_atm_interest_notifications",
]
var world_sequence_registrations: Dictionary = {}
var _world_sequence_definition_cache: Dictionary = {}

const WORLD_SEQUENCE_OUTCOME_CHANNELS := ["delivery_handoff", "heist_scene"]
const ENVIRONMENT_TEST_PLAYER_STATE_VERSION := 1
const ENVIRONMENT_TEST_PLAYER_STATE_FIELDS := [
	"bankroll", "grand_casino_chips", "economic_state", "inventory", "portable_ticket_piles",
	"active_item_id", "debt", "sals_forfeited_item_ids", "suspicion",
	"drunk_level", "alcoholic_level", "pending_drunk_absorption", "drunk_distortion_suppression_turns",
	"pending_bags", "crew_trust_by_member", "crew_grievance_ledger", "crew_grievance_sequence",
	"crew_pattern_memory", "crew_match_marks", "crew_contraband_stash", "crew_play_state",
	"run_spending_score",
]


func _init() -> void:
	_bind_run_facades()


# Each facade holds a weak reference to its owner. Rollback can restore the facade objects.
func _bind_run_facades() -> void:
	_crew_run_facade.bind(self)
	_grand_casino_run_facade.bind(self)
	_delivery_run_facade.bind(self)


func start_new(p_seed_text: String = "FOUNDATION-SEED", p_challenge_config: Dictionary = {}) -> void:
	_room_event_membership_pending_context = {}
	challenge_config = normalize_challenge(p_seed_text, p_challenge_config)
	seed_text = str(challenge_config.get("seed_text", "FOUNDATION-SEED"))
	seed_value = text_to_seed(challenge_key(challenge_config))
	rng_seed = seed_value
	rng_state = seed_value
	bankroll = DEFAULT_BANKROLL
	grand_casino_chips = 0
	economic_state = "stable"
	inventory = []
	portable_ticket_piles = {}
	active_item_id = ""
	invalidate_inventory_effect_cache()
	debt = []
	sals_forfeited_item_ids = []
	suspicion = {
		"level": 0,
		"cues": [],
		"local_levels": {},
	}
	_earned_baseline_luck = 0
	drunk_level = 0
	alcoholic_level = 0
	pending_drunk_absorption = []
	drunk_distortion_suppression_turns = 0
	current_environment = {}
	world_map = {}
	scenario_recent_by_archetype = {}
	environment_situation_cycles_by_node = {}
	_scenario_sequence_definition_cache = {}
	world_sequence_registrations = {}
	_world_sequence_definition_cache = {}
	grand_casino_room_states = {}
	grand_casino_staffing = {}
	rourke_current_room = ""
	rourke_current_spot = ""
	rourke_facing = "right"
	rourke_actions_until_move = ROURKE_MOVE_EVALUATION_ACTIONS
	rourke_off_floor_actions = 0
	rourke_floor_action_index = 0
	linda_cage_state = CasinoFloor.default_linda_cage_state()
	grand_casino_room_heat_accumulators = CasinoFloor.empty_room_heat_accumulators()
	rival_cheaters = []
	rival_cheater_day = 0
	rourke_escort_state = {}
	pending_triggered_events = []
	pending_bags = []
	active_triggered_event = {}
	_reset_event_cadence_state()
	music_arrangement_state = {}
	music_tempo_state = {}
	music_choreography_state = {}
	environment_history = []
	environment_history_archive_count = 0
	travel_journey_receipt = {}
	unlocked_travel = []
	ticket_exchange_cache = {}
	broken_wrapper_seals = {}
	crystal_ball_memory = {}
	narrative_flags = {"scratch_market_version": 4, "scratch_premium_market_start": 0, "scratch_appreciation_start": 0, "scratch_slow_market_start": 0, "scratch_intraday_start": 0, "crew_delivery_rules_version": 1, "crew_delivery_obligations": 0, "crew_delivery_post_miss": false, "crew_reputation": 0}
	story_flags = {}
	story_log = []
	story_log_archive_count = 0
	story_money_archive = RunMoneyFlowArchiveScript.normalize_archive({}, 0)
	crew_trust_by_member = CrewStateModelScript.default_trust()
	crew_grievance_ledger = []
	crew_jobs = {}
	crew_grievance_sequence = 0
	crew_job_sequence = 0
	_crew_job_host_capability = RefCounted.new()
	_crew_recruitment_host_capability = RefCounted.new()
	_world1_host_capability = RefCounted.new()
	_crew_heist_host_capability = RefCounted.new()
	_crew_heist_private_capsule = ""
	_crew_heist_private_fingerprint = ""
	_crew_private_authority_id = CrewTurnModelScript.new_authority_id()
	active_delivery_run = {}
	crew_pattern_memory = CrewPokerModelScript.default_observations()
	scenario_host_transaction_ledger = {}
	crew_match_marks = {}
	crew_contraband_stash = []
	crew_recruitment_encounters = CrewRecruitmentModelScript.new_encounter_state()
	crew_play_state = CrewPlayModelScript.default_state()
	crew_heist_state = CrewHeistModelScript.empty_state()
	_numbers_host_capability = RefCounted.new()
	numbers_state = _new_numbers_model()
	numbers_state.reset(seed_value)
	heat_history = []
	town_state = TownStateScript.new()
	town_state.generate(seed_value)
	town_state.bind_host_capability(_world1_host_capability)
	simulation_msec = 0
	surface_clock_checkpoint_msec = -1
	game_clock_minutes = GAME_CLOCK_START_MINUTE
	grand_casino_atm_interest_boundary_index = CageEconomyModelScript.boundary_index_at_or_before(game_clock_minutes)
	grand_casino_atm_interest_notifications = []
	closing_time_state = {}
	act_index = 0
	home_state = {}
	run_status = RUN_STATUS_ACTIVE
	run_failure_reason = FAILURE_NONE
	run_failure_message = ""
	run_spending_score = 0
	defer_next_bankroll_zero_failure = false
	_apply_starting_challenge_modifiers()
	if is_tutorial_run():
		narrative_flags["tutorial_active"] = true
		narrative_flags["tutorial_beat"] = 1
	SecurityPressure.record_heat_history(self, false)


func environment_test_player_state() -> Dictionary:
	var snapshot: Dictionary = {"version": ENVIRONMENT_TEST_PLAYER_STATE_VERSION, "crew_reputation": crew_reputation()}
	snapshot["baseline_luck"] = _earned_baseline_luck
	for field_name in ENVIRONMENT_TEST_PLAYER_STATE_FIELDS:
		var value: Variant = get(field_name)
		snapshot[field_name] = value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value
	return snapshot


func restore_environment_test_player_state(snapshot: Dictionary) -> bool:
	if int(snapshot.get("version", 0)) != ENVIRONMENT_TEST_PLAYER_STATE_VERSION:
		return false
	_earned_baseline_luck = clampi(int(snapshot.get("baseline_luck", _earned_baseline_luck)), BASELINE_LUCK_MIN, BASELINE_LUCK_MAX)
	for field_name in ENVIRONMENT_TEST_PLAYER_STATE_FIELDS:
		if not snapshot.has(field_name):
			continue
		var value: Variant = snapshot[field_name]
		set(field_name, value.duplicate(true) if typeof(value) in [TYPE_ARRAY, TYPE_DICTIONARY] else value)
	if snapshot.has("crew_reputation"):
		crew_change_reputation(int(snapshot["crew_reputation"]) - crew_reputation())
	invalidate_inventory_effect_cache()
	return true


func create_rng(stream_key: String = "") -> RngStream:
	var rng := RngStream.new()
	rng.configure(rng_seed, rng_state)
	if not stream_key.is_empty():
		return rng.fork(stream_key)
	return rng


func save_rng(rng: RngStream) -> void:
	if rng == null:
		return
	rng_seed = rng.seed_value
	rng_state = rng.state_value


func begin_act(p_act_index: int) -> void:
	act_index = maxi(1, p_act_index)
	if home_state.is_empty():
		home_state = {"act_index": act_index}
	else:
		home_state["act_index"] = act_index


func act_marker() -> int:
	return maxi(1, act_index)


func act_two_seam_payload() -> Dictionary:
	if run_status != RUN_STATUS_ENDED or not bool(narrative_flags.get("demo_victory", false)):
		return {}
	var demo_route := str(narrative_flags.get("demo_victory_route", "")).strip_edges()
	var seam_route := profile_victory_route_for_runtime(demo_route)
	if seam_route.is_empty():
		return {}
	var payload := {
		"schema_version": 2 if seam_route == CREW_HEIST_ROUTE else 1,
		"source_act": act_marker(),
		"target_act": 2,
		"victory_route": seam_route,
		"demo_victory_route": demo_route,
		"final_bankroll_band": act_seam_bankroll_band(bankroll),
		"story_flags": story_flags.duplicate(true),
		"route_payload": _act_seam_route_payload(seam_route),
	}
	return payload


static func act_seam_bankroll_band(bankroll_value: int) -> String:
	if bankroll_value < 50:
		return "empty_pockets"
	if bankroll_value < 150:
		return "walking_money"
	if bankroll_value < 400:
		return "solid_winnings"
	if bankroll_value < 800:
		return "heavy_envelope"
	return "house_money"


static func terminal_victory_route_definitions() -> Array:
	return TERMINAL_VICTORY_ROUTE_DEFINITIONS.duplicate(true)


static func terminal_crew_heist_outcomes() -> Array:
	var result: Array = []
	for outcome_value in CrewHeistModelScript.config().get("outcomes", []):
		if typeof(outcome_value) == TYPE_DICTIONARY:
			var outcome_id := str((outcome_value as Dictionary).get("id", "")).strip_edges()
			if not outcome_id.is_empty():
				result.append(outcome_id)
	return result


static func profile_victory_route_for_runtime(runtime_route: String) -> String:
	var clean_route := runtime_route.strip_edges()
	for definition_value in TERMINAL_VICTORY_ROUTE_DEFINITIONS:
		var definition: Dictionary = definition_value
		if str(definition.get("runtime_id", "")) == clean_route:
			return str(definition.get("profile_id", ""))
	return ""


static func report_outcome_key_for_runtime(runtime_route: String, heist_outcome: String = "") -> String:
	var clean_route := runtime_route.strip_edges()
	if TERMINAL_REPORT_ROUTE_ALIASES.has(clean_route):
		return str(TERMINAL_REPORT_ROUTE_ALIASES.get(clean_route, ""))
	for definition_value in TERMINAL_VICTORY_ROUTE_DEFINITIONS:
		var definition: Dictionary = definition_value
		if str(definition.get("runtime_id", "")) != clean_route:
			continue
		var direct_key := str(definition.get("report_outcome_key", "")).strip_edges()
		if not direct_key.is_empty():
			return direct_key
		var prefix := str(definition.get("report_outcome_prefix", ""))
		var branch := heist_outcome.strip_edges()
		var outcomes := terminal_crew_heist_outcomes()
		if not outcomes.has(branch):
			branch = "somebody_got_pinched"
		return "%s%s" % [prefix, branch]
	return ""


func _act_seam_route_payload(seam_route: String) -> Dictionary:
	match seam_route:
		"players_card_cashout":
			return {
				"hook": "players_card_open_rooms",
				"house_attention": "valued_guest",
				"tone": "invited",
			}
		"showdown":
			return {
				"hook": "rourke_remembers",
				"house_attention": "watched_exit",
				"tone": "marked",
			}
		CREW_HEIST_ROUTE:
			var heist_payload := {
				"hook": "town_remembers",
				"outcome_band": str(crew_heist_state.get("outcome", "somebody_got_pinched")),
				"plan_id": str(crew_heist_state.get("plan_id", "")),
				"tone": "crew_exit",
			}
			var scar_id := str(JsonCoerceScript._copy_dict(crew_heist_state.get("getaway", {})).get("scar", ""))
			if not scar_id.is_empty():
				heist_payload["story_scar"] = scar_id
			return heist_payload
		_:
			return {}


func selected_home_archetype_id() -> String:
	var selection := str(challenge_modifiers().get("home_archetype_id", HOME_SELECTION_RANDOM)).strip_edges()
	if selection.is_empty():
		return HOME_SELECTION_RANDOM
	return selection


func initialize_home_from_profile(home_archetype: Dictionary, node_id: String, profile: Dictionary) -> void:
	HomeManagement.initialize_from_profile(self, home_archetype, node_id, profile)


func game_day() -> int:
	return maxi(1, int(floor(float(maxi(0, game_clock_minutes)) / 1440.0)) + 1)


func game_minute_of_day() -> int:
	return maxi(0, game_clock_minutes) % 1440


func clock_display_text(include_day: bool = true) -> String:
	return PlayerTextScript.format_game_clock(game_clock_minutes, include_day)


func advance_game_clock_minutes(amount: int) -> Dictionary:
	return advance_game_clock_minutes_in_steps.call(amount)


func advance_game_clock_minutes_in_steps(amount: int, frame_boundary: Signal = Signal()) -> Dictionary:
	if amount <= 0 or is_terminal():
		return {"ok": true, "applied": false, "errors": []}
	var previous_minutes := game_clock_minutes
	var previous_day := game_day()
	var next_minutes := maxi(0, game_clock_minutes + amount)
	var next_day := maxi(1, int(floor(float(next_minutes) / 1440.0)) + 1)
	var clock_delivery_will_resolve := delivery_has_active_run() \
		and str(active_delivery_run.get("deadline_kind", DeliveryRunModelScript.DEADLINE_ACTIONS)) == DeliveryRunModelScript.DEADLINE_CLOCK \
		and CrewDeliveryScheduleScript.next_deadline(active_delivery_run) <= next_minutes
	var delivery_window_opened := false
	if delivery_has_active_run():
		for target in active_delivery_run.get("targets", []):
			if str(target.get("status", "pending")) == "delivered": continue
			var window := CrewDeliveryScheduleScript.window_for(active_delivery_run, str(target.get("node_id", "")))
			if previous_minutes < int(window.get("opens", 0)) and next_minutes >= int(window.get("opens", 0)) and next_minutes < int(window.get("closes", 0)):
				delivery_window_opened = true
	var clock_membership_will_change := clock_delivery_will_resolve or delivery_window_opened or next_day > previous_day
	var rollback_run := capture_runtime_rollback() if clock_membership_will_change else {}
	game_clock_minutes = next_minutes
	var delivery_resolved := false
	if delivery_has_active_run() and str(active_delivery_run.get("deadline_kind", DeliveryRunModelScript.DEADLINE_ACTIONS)) == DeliveryRunModelScript.DEADLINE_CLOCK:
		active_delivery_run = DeliveryRunModelScript.advance_clock(active_delivery_run, game_clock_minutes)
		if str(active_delivery_run.get("status", "")) == "resolved":
			var delivery_result := _apply_delivery_resolution()
			if not bool(delivery_result.get("ok", false)):
				restore_runtime_rollback(rollback_run)
				return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(delivery_result.get("errors", []))}
			delivery_resolved = true
	CasinoFinance.process_atm_interest_boundaries(self, previous_minutes, game_clock_minutes)
	if next_day > previous_day:
		CasinoFloor.advance_staff_day_rollovers(self, previous_day, next_day)
		HomeManagement.advance_day_rollovers(self, previous_day, next_day)
	if clock_membership_will_change and not current_environment.is_empty():
		if not frame_boundary.is_null():
			await frame_boundary
		var membership := await prepare_current_environment_membership_in_steps(false, frame_boundary)
		if not bool(membership.get("ok", false)):
			restore_runtime_rollback(rollback_run)
			return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(membership.get("errors", []))}
	CharacterOfferModelScript.synchronize(self)
	return {"ok": true, "applied": true, "delivery_resolved": delivery_resolved, "delivery_window_opened": delivery_window_opened, "errors": []}


func _numbers_past_post_race_active() -> bool:
	if numbers_state == null or not bool(numbers_state.knowledge.get("assembled", false)):
		return false
	var status := numbers_state.status()
	if not bool(status.get("posted", false)) or str(status.get("published_number", "")).is_empty():
		return false
	var post := int(status.get("post_action", 0))
	for venue_value in JsonCoerceScript._copy_array(status.get("venue_status", [])):
		if typeof(venue_value) != TYPE_DICTIONARY:
			continue
		var venue: Dictionary = venue_value
		if bool(venue.get("open", false)) and int(venue.get("close_action", 0)) > post:
			return true
	return false


func advance_numbers_past_post_travel_actions(travel_minutes: int) -> int:
	if travel_minutes <= 0 or is_terminal() or not _numbers_past_post_race_active():
		return 0
	var actions := maxi(1, int(ceil(float(travel_minutes) / float(ACTION_CLOCK_MINUTES))))
	var rollback_run := to_dict()
	_advance_global_boundary_start(actions)
	_advance_global_boundary_after_encounter(actions)
	_advance_global_boundary_before_local_cooldown(actions)
	if not _advance_global_boundary_finish(actions):
		from_dict(rollback_run)
		return 0
	return actions


func closing_time_status() -> Dictionary:
	return SaveNormalization.normalize_closing_time_state(closing_time_state)


func closing_time_active() -> bool:
	return not closing_time_state.is_empty() and not str(closing_time_state.get("phase", "")).is_empty()


func closing_time_forced_travel_required() -> bool:
	return str(closing_time_state.get("phase", "")) == CLOSING_TIME_PHASE_FORCED_TRAVEL


func begin_closing_time(environment_data: Dictionary, current_minute: int, grace_actions: int = CLOSING_TIME_DEFAULT_GRACE_ACTIONS) -> Dictionary:
	var environment_id := str(environment_data.get("id", environment_data.get("world_node_id", environment_data.get("archetype_id", "")))).strip_edges()
	var display_name := str(environment_data.get("display_name", environment_id.replace("_", " ").capitalize()))
	closing_time_state = SaveNormalization.normalize_closing_time_state({
		"phase": CLOSING_TIME_PHASE_GRACE,
		"environment_id": environment_id,
		"world_node_id": str(environment_data.get("world_node_id", environment_data.get("archetype_id", ""))).strip_edges(),
		"archetype_id": str(environment_data.get("archetype_id", environment_id)).strip_edges(),
		"display_name": display_name,
		"started_game_clock_minutes": maxi(0, game_clock_minutes),
		"started_minute_of_day": clampi(current_minute, 0, EnvironmentHours.MINUTES_PER_DAY - 1),
		"grace_actions_remaining": maxi(0, grace_actions),
		"message": "%s is closing." % display_name,
	})
	return closing_time_state.duplicate(true)


func spend_closing_time_grace_action() -> Dictionary:
	if closing_time_state.is_empty():
		return {}
	var state := SaveNormalization.normalize_closing_time_state(closing_time_state)
	var remaining := maxi(0, int(state.get("grace_actions_remaining", 0)))
	if remaining > 0:
		remaining -= 1
	state["grace_actions_remaining"] = remaining
	if remaining <= 0:
		state["phase"] = CLOSING_TIME_PHASE_FORCED_TRAVEL
		state["message"] = "%s is closed. Choose a route out." % str(state.get("display_name", "This venue"))
	closing_time_state = state
	return state.duplicate(true)


func clear_closing_time_state() -> void:
	closing_time_state = {}


func home_is_active() -> bool:
	return not home_state.is_empty() and bool(home_state.get("active", false)) and not bool(home_state.get("lost", false))


func is_current_home_environment() -> bool:
	if current_environment.is_empty() or str(current_environment.get("kind", "")) != "home":
		return false
	if not home_is_active():
		return false
	var node_id := str(current_environment.get("world_node_id", current_environment.get("archetype_id", ""))).strip_edges()
	var home_node_id := str(home_state.get("home_node_id", "")).strip_edges()
	return home_node_id.is_empty() or node_id == home_node_id


func sleep_at_home() -> Dictionary:
	return HomeManagement.sleep(self)


func home_status_summary() -> String:
	return HomeManagement.status_summary(self)


func home_tenure_status() -> Dictionary:
	return HomeManagement.tenure_status(self)


func home_tenure_action_status() -> Dictionary:
	return HomeManagement.tenure_action_status(self)


func pay_home_tenure() -> Dictionary:
	return HomeManagement.pay_tenure(self)


func current_home_containers() -> Array:
	if current_environment.is_empty():
		return []
	return HomeManagement.normalize_containers(JsonCoerceScript._copy_array(current_environment.get("home_containers", [])))


func place_home_container(item_id: String, display_name: String, capacity: int) -> Dictionary:
	return HomeManagement.place_container(self, item_id, display_name, capacity)


func transfer_item_to_home_container(container_id: String, item_id: String) -> Dictionary:
	return HomeManagement.store_item(self, container_id, item_id)


func transfer_item_from_home_container(container_id: String, item_id: String) -> Dictionary:
	return HomeManagement.retrieve_item(self, container_id, item_id)


func transfer_item_between_home_containers(from_container_id: String, to_container_id: String, item_id: String) -> Dictionary:
	return HomeManagement.move_item(self, from_container_id, to_container_id, item_id)


func lose_home(reason: String = "lost") -> Dictionary:
	return HomeManagement.lose_home(self, reason)


func room_presentation_revision() -> int:
	return _room_presentation_publication.get_instance_id() if _room_presentation_publication != null else 0


func room_presentation_snapshot() -> Dictionary:
	return _room_presentation_publication.snapshot() if _room_presentation_publication != null else {}


func publish_room_presentation() -> Dictionary:
	return RoomMembership.publish_in_steps.call(self)


func validate_room_action_authority(require_renderer_proofs: bool = true) -> Dictionary:
	if _room_presentation_publication != null:
		var accepted: Dictionary = _room_presentation_publication.proof_for_live_environment(current_environment)
		if not accepted.is_empty(): return accepted
	return RoomPresentationPublicationScript.validate(current_environment, require_renderer_proofs)


func reconcile_current_environment_object_manifest(refresh_layout: bool = false) -> Dictionary:
	return RoomMembership.reconcile_manifest_in_steps.call(self, refresh_layout)


func reconcile_environment_object_membership(environment: Dictionary) -> Dictionary:
	return RoomMembership.reconcile_in_steps.call(self, environment, true)


func _publish_scenario_membership_candidate(candidate: Dictionary, result_value: Dictionary, operation_label: String) -> Dictionary:
	return RoomMembership.publish_scenario_candidate(self, candidate, result_value, operation_label)


func prepare_current_environment_object_membership_for_publication() -> Dictionary:
	return prepare_current_environment_membership_in_steps.call(false)


func prepare_current_environment_membership_in_steps(reuse_accepted_membership: bool, frame_boundary: Signal = Signal()) -> Dictionary:
	return await RoomMembership.prepare_in_steps(self, reuse_accepted_membership, frame_boundary)


func prepare_new_room_event_membership_for_publication(library: ContentLibrary) -> Dictionary:
	return RoomMembership.prepare_new_event(self, library)


func prepare_resolved_event_membership_for_publication(event_id: String, profile_stages: bool = false, next_archetype_additions: Array = []) -> Dictionary:
	return RoomMembership.prepare_resolved_event(self, event_id, profile_stages, next_archetype_additions)


func simulation_time_msec() -> int:
	return maxi(0, simulation_msec)


func create_event_cadence_rng() -> RngStream:
	event_cadence_rng_create_call_count += 1
	_ensure_event_cadence()
	var rng := RngStream.new()
	rng.configure(int(event_cadence.get("rng_seed", seed_value)), int(event_cadence.get("rng_state", seed_value)))
	return rng


func save_event_cadence_rng(rng: RngStream) -> void:
	event_cadence_rng_save_call_count += 1
	if rng == null:
		return
	_ensure_event_cadence()
	event_cadence["rng_seed"] = rng.seed_value
	event_cadence["rng_state"] = rng.state_value


func event_cadence_begin_visit(environment_data: Dictionary) -> void:
	_ensure_event_cadence()
	var visit_key := _event_cadence_visit_key(environment_data)
	if visit_key.is_empty() or visit_key == str(event_cadence.get("visit_key", "")):
		return
	var rng := create_event_cadence_rng()
	var fires_this_visit := rng.randi_range(1, 100) <= EVENT_CADENCE_VISIT_EVENT_CHANCE_PERCENT
	var action_index := int(event_cadence.get("action_index", 0))
	event_cadence["visit_key"] = visit_key
	event_cadence["visit_should_fire"] = fires_this_visit
	event_cadence["visit_min_action"] = action_index + rng.randi_range(1, 3)
	event_cadence["visit_event_count"] = 0
	event_cadence["visit_event_ids"] = []
	event_cadence["visit_count"] = int(event_cadence.get("visit_count", 0)) + 1
	if not fires_this_visit:
		event_cadence["quiet_visit_count"] = int(event_cadence.get("quiet_visit_count", 0)) + 1
	save_event_cadence_rng(rng)


func event_cadence_advance_actions(amount: int = 1) -> void:
	_ensure_event_cadence()
	event_cadence["action_index"] = maxi(0, int(event_cadence.get("action_index", 0)) + maxi(0, amount))


func event_cadence_allows_world_event(event_id: String, trigger_type: String, source: String, event_definition: Dictionary = {}) -> bool:
	if event_id == "crew_favor_delivery": return crew_package_solicitation_available()
	_ensure_event_cadence()
	var cadence_value: Variant = event_definition.get("cadence", {})
	var cadence: Dictionary = cadence_value if typeof(cadence_value) == TYPE_DICTIONARY else {}
	if not event_cadence_can_open_modal() and not bool(cadence.get("queue_while_modal", false)):
		return false
	if event_cadence_event_bypasses_budget(event_id, trigger_type, source, event_definition):
		return true
	var action_index := int(event_cadence.get("action_index", 0))
	if not bool(event_cadence.get("visit_should_fire", false)):
		return false
	if int(event_cadence.get("visit_event_count", 0)) >= 1:
		return false
	if action_index < int(event_cadence.get("visit_min_action", 0)):
		return false
	if action_index - int(event_cadence.get("last_world_event_action", -9999)) < EVENT_CADENCE_GLOBAL_GAP_ACTIONS:
		return false
	var visit_event_ids_value: Variant = event_cadence.get("visit_event_ids", [])
	var visit_event_ids: Array = visit_event_ids_value if typeof(visit_event_ids_value) == TYPE_ARRAY else []
	if visit_event_ids.has(event_id):
		return false
	return true


func event_cadence_event_bypasses_budget(event_id: String, trigger_type: String, source: String, event_definition: Dictionary = {}) -> bool:
	var normalized_id := event_id.strip_edges()
	var cadence_value: Variant = event_definition.get("cadence", {})
	var cadence: Dictionary = cadence_value if typeof(cadence_value) == TYPE_DICTIONARY else {}
	if bool(cadence.get("bypass_budget", false)):
		return true
	if [GRAND_CASINO_SHOWDOWN_EVENT_ID, GRAND_CASINO_HIGH_ROLLER_EVENT_ID, "the_collector", "family_loan"].has(normalized_id):
		return true
	if ["event_chain", "debt", "lender", "showdown"].has(source):
		return true
	var conditions_value: Variant = event_definition.get("conditions", {})
	var conditions: Dictionary = conditions_value if typeof(conditions_value) == TYPE_DICTIONARY else {}
	if bool(conditions.get("requires_overdue_debt", false)):
		return true
	return trigger_type == "manual" and source == "event"


func event_cadence_weight_for_event(event_id: String) -> int:
	_ensure_event_cadence()
	var seen_counts_value: Variant = event_cadence.get("seen_event_counts", {})
	var seen_counts: Dictionary = seen_counts_value if typeof(seen_counts_value) == TYPE_DICTIONARY else {}
	return 25 if int(seen_counts.get(event_id, 0)) > 0 else 100


func event_cadence_note_event_enqueued(event_id: String, world_budgeted: bool = true) -> void:
	var normalized_id := event_id.strip_edges()
	if normalized_id.is_empty():
		return
	_ensure_event_cadence()
	var action_index := int(event_cadence.get("action_index", 0))
	var seen_counts := JsonCoerceScript._copy_dict(event_cadence.get("seen_event_counts", {}))
	seen_counts[normalized_id] = int(seen_counts.get(normalized_id, 0)) + 1
	event_cadence["seen_event_counts"] = seen_counts
	if not world_budgeted:
		return
	var visit_event_ids := JsonCoerceScript._copy_array(event_cadence.get("visit_event_ids", []))
	if not visit_event_ids.has(normalized_id):
		visit_event_ids.append(normalized_id)
	event_cadence["visit_event_ids"] = visit_event_ids
	event_cadence["visit_event_count"] = int(event_cadence.get("visit_event_count", 0)) + 1
	event_cadence["last_world_event_action"] = action_index


func event_cadence_can_open_modal() -> bool:
	_ensure_event_cadence()
	var action_index := int(event_cadence.get("action_index", 0))
	var last_closed := int(event_cadence.get("last_modal_closed_action", -9999))
	return action_index - last_closed >= EVENT_CADENCE_BREATHER_ACTIONS


func event_cadence_note_modal_closed() -> void:
	_ensure_event_cadence()
	event_cadence["last_modal_closed_action"] = int(event_cadence.get("action_index", 0))


func event_cadence_summary() -> Dictionary:
	_ensure_event_cadence()
	return {
		"action_index": int(event_cadence.get("action_index", 0)),
		"visit_key": str(event_cadence.get("visit_key", "")),
		"visit_should_fire": bool(event_cadence.get("visit_should_fire", false)),
		"visit_event_count": int(event_cadence.get("visit_event_count", 0)),
		"quiet_visit_count": int(event_cadence.get("quiet_visit_count", 0)),
		"visit_count": int(event_cadence.get("visit_count", 0)),
		"last_world_event_action": int(event_cadence.get("last_world_event_action", -9999)),
	}


func _ensure_event_cadence() -> void:
	if event_cadence.is_empty():
		_reset_event_cadence_state()


func _reset_event_cadence_state() -> void:
	event_cadence = _new_event_cadence_state()


func _new_event_cadence_state() -> Dictionary:
	var base_rng := RngStream.new()
	base_rng.configure(seed_value, seed_value)
	var cadence_rng := base_rng.fork("event_cadence")
	return {
		"rng_seed": cadence_rng.seed_value,
		"rng_state": cadence_rng.state_value,
		"action_index": 0,
		"last_world_event_action": -9999,
		"last_modal_closed_action": -9999,
		"visit_key": "",
		"visit_should_fire": false,
		"visit_min_action": 0,
		"visit_event_count": 0,
		"visit_event_ids": [],
		"seen_event_counts": {},
		"visit_count": 0,
		"quiet_visit_count": 0,
	}


func _event_cadence_visit_key(environment_data: Dictionary) -> String:
	var environment_id := str(environment_data.get("id", "")).strip_edges()
	if environment_id.is_empty():
		environment_id = str(environment_data.get("world_node_id", environment_data.get("archetype_id", ""))).strip_edges()
	if environment_id.is_empty():
		return ""
	return "%s#%d" % [environment_id, environment_travel_count()]


func scenario_preflight_environment_change(source_id: String = "", target_id: String = "", travel_kind: String = "") -> Dictionary:
	if travel_kind == "world" and not GRAND_CASINO_ARCHETYPE_IDS.has(target_id) and grand_casino_outward_travel_locked():
		return {"ok": false, "inactive": false, "errors": [GRAND_CASINO_ROURKE_TRAVEL_LOCK_MESSAGE]}
	return {"ok": true, "inactive": true, "errors": []}


func reconcile_health_inspector_venue_scope() -> bool:
	if int(narrative_flags.get("health_inspector_closing_actions", 0)) <= 0:
		return false
	var origin := str(narrative_flags.get("health_inspector_origin_environment_id", "")).strip_edges()
	if origin.is_empty():
		for index in range(story_log.size() - 1, -1, -1):
			var entry: Dictionary = story_log[index]
			if str(entry.get("type", "")) != "event" or str(entry.get("event_id", "")) != "health_inspector":
				continue
			if str(entry.get("choice_id", "")) == "finish_one":
				origin = str(entry.get("environment_id", "")).strip_edges()
			break
		if not origin.is_empty():
			narrative_flags["health_inspector_origin_environment_id"] = origin
	if origin.is_empty():
		return false
	if str(current_environment.get("id", "")) == origin:
		return true
	var layers := JsonCoerceScript._copy_dict(current_environment.get("layer_states", {}))
	for layer_value in layers.values():
		if typeof(layer_value) == TYPE_DICTIONARY and str((layer_value as Dictionary).get("id", "")) == origin:
			return true
	narrative_flags["health_inspector_closing_actions"] = 0
	return false


func set_environment(environment_data: Dictionary, debug_timing: Dictionary = {}) -> Dictionary:
	return install_environment_in_steps.call(environment_data, debug_timing)


func install_environment_in_steps(environment_data: Dictionary, debug_timing: Dictionary = {}, frame_boundary: Signal = Signal()) -> Dictionary:
	var perf_timing_enabled := not debug_timing.is_empty()
	var perf_stage_started_usec := Time.get_ticks_usec() if perf_timing_enabled else 0
	var previous_was_grand_casino := _is_grand_casino_environment(current_environment)
	var destination_sequence_state := ScenarioSequenceRuntimeScript.normalize_state(environment_data.get("scenario_sequence_state", {}))
	var destination_is_revisit := environment_data.has("departed_game_clock_minutes") or not destination_sequence_state.is_empty() and (
		int(destination_sequence_state.get("boundary_serial", 0)) > 0
		or str(destination_sequence_state.get("status", ScenarioSequenceRuntimeScript.STATUS_ACTIVE)) != ScenarioSequenceRuntimeScript.STATUS_ACTIVE
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("command_receipts", [])).is_empty()
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("fact_receipts", [])).is_empty()
		or not JsonCoerceScript._copy_array(destination_sequence_state.get("visit_receipts", [])).is_empty()
	)
	var departure_check := scenario_preflight_environment_change()
	if perf_timing_enabled:
		debug_timing["initial_preflight"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not bool(departure_check.get("ok", false)):
		return {"ok": false, "applied": false, "errors": JsonCoerceScript._copy_array(departure_check.get("errors", []))}
	if not current_environment.is_empty():
		if is_layered_environment():
			store_current_environment_layer_state()
		if _is_grand_casino_environment(current_environment):
			store_grand_casino_room_environment(current_environment)
		if frame_boundary.is_null():
			store_current_world_node_environment()
		else:
			await prepare_current_environment_membership_in_steps(false, frame_boundary)
		var entered_minutes := maxi(0, int(current_environment.get("entered_game_clock_minutes", game_clock_minutes)))
		var stamped_departure := int(current_environment.get("departed_game_clock_minutes", -1))
		var departed_minutes := game_clock_minutes
		if stamped_departure >= entered_minutes and stamped_departure <= game_clock_minutes:
			departed_minutes = stamped_departure
		current_environment["departed_game_clock_minutes"] = maxi(entered_minutes, departed_minutes)
		capture_portable_ticket_piles_from_environment(current_environment, true)
		SecurityPressure.store_current_local_suspicion(self)
		environment_history.append(_environment_history_entry(current_environment))
		_compact_environment_history()
	if perf_timing_enabled:
		debug_timing["source_persist"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not frame_boundary.is_null():
		await frame_boundary
	CharacterOfferModelScript.expire_departure(self)
	current_environment = SaveNormalization.normalize_environment(environment_data)
	_retain_world_sequences_bound_to_environment(current_environment)
	if perf_timing_enabled:
		debug_timing["destination_normalize"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	var destination_scenario_state := ScenarioEngineScript.normalize_state(current_environment.get("scenario_state", {}))
	var destination_scenario_targets_layer := destination_scenario_state.is_empty() or ScenarioEngineScript.state_targets_environment(destination_scenario_state, current_environment)
	if not destination_scenario_targets_layer:
		ScenarioEngineScript.deactivate_environment_sequence_projection(current_environment)
	elif bool(current_environment.get("scenario_semantic_ready", false)) or current_environment.has("scenario_sequence_state") or current_environment.has("scenario_sequence_migration"):
		ScenarioEngineScript.migrate_environment_sequence(
			current_environment,
			{},
			"%d:set_environment:%s" % [seed_value, str(current_environment.get("world_node_id", current_environment.get("archetype_id", "")))]
		)
	if perf_timing_enabled:
		debug_timing["sequence_migration"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	var destination_node_id := str(current_environment.get("world_node_id", current_environment.get("archetype_id", ""))).strip_edges()
	var destination_definition := _seeded_scenario_definition_for_node_readonly(destination_node_id)
	if not destination_scenario_targets_layer:
		destination_definition = {}
	if perf_timing_enabled:
		debug_timing["sequence_definition_lookup"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if destination_definition.is_empty():
		destination_definition = ScenarioSession.sequence_definition_readonly(self)
	var destination_sequence_value: Variant = destination_definition.get("sequence", {})
	if typeof(destination_sequence_value) == TYPE_DICTIONARY and not (destination_sequence_value as Dictionary).is_empty():
		if perf_timing_enabled:
			debug_timing["sequence_definition_presence"] = Time.get_ticks_usec() - perf_stage_started_usec
			perf_stage_started_usec = Time.get_ticks_usec()
		current_environment.erase("scenario_semantic_ready")
		var persisted_inventory_matches := ScenarioFinalizer.persisted_scenario_inventory_matches_environment(current_environment)
		if not persisted_inventory_matches:
			current_environment.erase("scenario_semantic_inventory")
		current_environment.erase("scenario_base_interactions")
		current_environment.erase("scenario_base_actors")
		if not persisted_inventory_matches or not ScenarioFinalizer.base_producer_context_valid(JsonCoerceScript._copy_dict(current_environment.get("scenario_base_producer_context", {}))):
			current_environment.erase("scenario_base_producer_context")
		current_environment.erase("scenario_semantic_action_digest")
		current_environment.erase("scenario_sequence_pending_visit_id")
	if perf_timing_enabled:
		debug_timing["sequence_definition_prepare"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not frame_boundary.is_null():
		await frame_boundary
	CharacterChainModelScript.apply_to_environment(self, current_environment)
	if perf_timing_enabled:
		debug_timing["character_chain"] = Time.get_ticks_usec() - perf_stage_started_usec
		perf_stage_started_usec = Time.get_ticks_usec()
	if not _crew_heist_sync_live_table_event(CrewHeistModelScript.normalize_state(crew_heist_state)):
		return {
			"ok": false,
			"applied": false,
			"errors": ["Crew heist live-table membership could not be reconciled in the destination."],
		}
	if numbers_state != null and str(current_environment.get("archetype_id", "")) == "small_underground_casino":
		var posted_status := numbers_state.status()
		if bool(posted_status.get("posted", false)):
			numbers_state.reveal_number(int(posted_status.get("day", 0)), "punchline_post")
	current_environment.erase("departed_game_clock_minutes")
	CasinoRewards.reconcile_invitation_uniqueness(self)
	restore_portable_ticket_piles_to_environment(current_environment)
	current_environment["entered_game_clock_minutes"] = maxi(0, game_clock_minutes)
	if _is_grand_casino_environment(current_environment):
		store_grand_casino_room_environment(current_environment)
	_apply_sals_forfeited_shelf_to_current_environment()
	var next_environment := current_environment
	unlocked_travel = _unique_strings(
		JsonCoerceScript._copy_array(next_environment.get("travel_hooks", [])) + JsonCoerceScript._copy_array(next_environment.get("next_archetypes", []))
	)
	_activate_current_local_suspicion(false)
	SecurityPressure.record_heat_history(self, true)
	if previous_was_grand_casino and not _is_grand_casino_environment(current_environment):
		_clear_grand_casino_clean_cashout_ready()
	event_cadence_begin_visit(current_environment)
	if destination_is_revisit:
		scenario_reenter_current(_event_cadence_visit_key(current_environment))
	music_arrangement_state = {
		"visit_id": _event_cadence_visit_key(current_environment),
		"track_id": "",
		"recipe_id": "",
		"cursor": 0,
		"harmonic_section": "A",
		"last_phrase_event_index": -1,
		"last_phrase_event_token": "",
		"phrase_slot": 0,
		"section_history": [],
		"selected_variant_ids": {},
		"role_epochs": {},
		"selected_role_epochs": {},
	}
	music_tempo_state = {}
	music_choreography_state = {}
	CasinoRewards.initialize_objective_runtime(self)
	_initialize_grand_casino_staffing()
	CasinoFloor.initialize(self)
	CasinoFloor.queue_entry_cue(self, previous_was_grand_casino)
	BarPoolWager.depart(self)
	_evaluate_immediate_terminal_state()
	reconcile_current_environment_object_manifest(true)
	if perf_timing_enabled:
		debug_timing["destination_models"] = Time.get_ticks_usec() - perf_stage_started_usec
	CharacterOfferModelScript.synchronize(self)
	reconcile_health_inspector_venue_scope()
	return {"ok": true, "applied": true, "errors": []}


func _retain_world_sequences_bound_to_environment(environment: Dictionary) -> void:
	if not environment.has(CrewWorldSequenceAdapterScript.CONTAINER_KEY):
		return
	var destination_node := str(environment.get("world_node_id", environment.get("archetype_id", environment.get("id", "")))).strip_edges()
	var container := JsonCoerceScript._copy_dict(environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {}))
	var retained: Dictionary = {}
	for token_value in container.keys():
		var token := str(token_value)
		var entry := JsonCoerceScript._copy_dict(container.get(token_value, {}))
		var selector := JsonCoerceScript._copy_dict(entry.get("mount_selector", {}))
		if str(selector.get("node_id", "")).strip_edges() == destination_node:
			retained[token] = entry
	if retained.is_empty():
		environment.erase(CrewWorldSequenceAdapterScript.CONTAINER_KEY)
	else:
		environment[CrewWorldSequenceAdapterScript.CONTAINER_KEY] = retained


func set_world_map(map_data: Dictionary) -> void:
	world_map = WorldMap.normalize(map_data)


func ensure_music_arrangement_state(track_id: String, recipe_id: String, first_section: String = "A") -> Dictionary:
	return MusicArrangement.ensure_arrangement_state(self, track_id, recipe_id, first_section)


func advance_music_arrangement_phrase(track_id: String, recipe_id: String, sections: Array, phrase_event: Dictionary, role_policies: Dictionary = {}) -> Dictionary:
	return MusicArrangement.advance_arrangement_phrase(self, track_id, recipe_id, sections, phrase_event, role_policies)


func remember_music_arrangement_selection(track_id: String, selected_variant_ids: Dictionary, selected_role_epochs: Dictionary) -> void:
	if str(music_arrangement_state.get("track_id", "")) != track_id:
		return
	music_arrangement_state["selected_variant_ids"] = selected_variant_ids.duplicate(true)
	music_arrangement_state["selected_role_epochs"] = selected_role_epochs.duplicate(true)


func remember_music_tempo_state(state: Dictionary) -> void:
	music_tempo_state = MusicArrangement.normalize_tempo_state(state)


func remember_music_choreography_state(state: Dictionary) -> void:
	music_choreography_state = MusicArrangement.normalize_choreography_state(state)


func has_world_map() -> bool:
	return not world_map.is_empty()


func current_world_node_id() -> String:
	if world_map.is_empty():
		var node_id := str(current_environment.get("world_node_id", "")).strip_edges()
		return node_id if not node_id.is_empty() else str(current_environment.get("archetype_id", "")).strip_edges()
	return WorldMap.current_node_id(world_map)


func scenario_for_node(node_id: String) -> Dictionary:
	return ScenarioSession.for_node(self, node_id)


func scenario_sequence_definition() -> Dictionary:
	return ScenarioSession.sequence_definition_readonly(self).duplicate(true)


func cache_runtime_scenario_definition(definition: Dictionary) -> bool:
	var definition_id := str(definition.get("id", definition.get("scenario_id", ""))).strip_edges()
	if definition_id.is_empty():
		return false
	var validated_sequence := bool(definition.get(ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER, false)) \
		and ScenarioSequenceSchemaScript.is_sequence(definition)
	var resolved_without_sequence := bool(definition.get(ScenarioEngineScript.RESOLVED_SEQUENCE_CATALOG_MARKER, false)) \
		and not ScenarioSequenceSchemaScript.is_sequence(definition)
	if not validated_sequence and not resolved_without_sequence:
		return false
	_scenario_sequence_definition_cache[definition_id] = definition.duplicate(true)
	return true


func world_sequence_schedule_mount(package_id: String, public_instance_token: String, node_id_value: String) -> Dictionary:
	var entry := WorldSequencePackageCatalogScript.entry(package_id)
	if entry.is_empty():
		return {"ok": false, "owner_token": "", "errors": ["registered world sequence package is unavailable"]}
	var delivery := DeliveryRunModelScript.snapshot(active_delivery_run)
	var trusted_instance := str(delivery.get("job_id", "")).strip_edges()
	if trusted_instance.is_empty(): trusted_instance = str(delivery.get("run_id", "")).strip_edges()
	var targets := JsonCoerceScript._copy_array(delivery.get("targets", []))
	var trusted_node := str(JsonCoerceScript._copy_dict(targets[0]).get("node_id", "")).strip_edges() if targets.size() == 1 else ""
	if trusted_instance.is_empty() or trusted_instance != public_instance_token or trusted_node.is_empty() or trusted_node != node_id_value:
		return {"ok": false, "owner_token": "", "errors": ["world sequence schedule does not match the live delivery registration"]}
	return WorldSequences.register_trusted_entry(self, entry, trusted_instance, trusted_node)


func world_sequence_schedule_heist_mount(action: String, host_capability: Variant = null) -> Dictionary:
	return WorldSequences.schedule_heist_mount(self, action, host_capability)


func world_sequence_activate_current_mounts() -> Dictionary:
	return WorldSequences.activate_current_mounts(self)


func world_sequence_projection(token: String) -> Dictionary:
	if token == CrewWorldSequenceAdapterScript.RESERVED_ENVIRONMENT_OWNER_TOKEN: return scenario_sequence_projection()
	return CrewWorldSequenceAdapterScript.projection(current_environment, token, WorldSequences.definition(self, token))


func world_sequence_mounted_owner_for_channel(channel_id: String, node_id: String = "") -> String:
	return WorldSequences.mounted_owner_for_channel(self, channel_id, node_id)


func world_sequence_scheduled_owner_for_channel(channel_id: String, node_id: String, public_instance_token: String) -> String:
	return WorldSequences.scheduled_owner_for_channel(self, channel_id, node_id, public_instance_token)


func delivery_world_sequence_owner_for_presentation(node_id: String) -> String:
	if not delivery_has_active_run(): return ""
	var delivery := delivery_snapshot()
	var public_instance_token := str(delivery.get("job_id", "")).strip_edges()
	if public_instance_token.is_empty(): public_instance_token = str(delivery.get("run_id", "")).strip_edges()
	return world_sequence_scheduled_owner_for_channel("delivery_handoff", node_id, public_instance_token)


func world_sequence_owner_for_public_instance(channel_id: String, public_instance_token: String) -> String:
	return WorldSequences.owner_for_public_instance(self, channel_id, public_instance_token)


func world_sequence_composed_projection() -> Dictionary:
	return CrewWorldSequenceAdapterScript.composed_projection(current_environment, _world_sequence_definition_cache, scenario_sequence_projection())


func world_sequence_command(options: FunctionOptions.WorldSequenceCommandOptions) -> Dictionary:
	return WorldSequences.command(self, options)


func world_sequence_sync_owner(token: String, owner_active: bool, reason: String = "owner_ended") -> Dictionary:
	return WorldSequences.sync_owner(self, token, owner_active, reason)


func world_sequence_unmount(token: String, reason: String = "abandoned") -> Dictionary:
	return world_sequence_sync_owner(token, false, reason)


func world_sequence_pending_outcomes(token: String) -> Array:
	WorldSequences.refresh_registration(self, token)
	return JsonCoerceScript._copy_array(JsonCoerceScript._copy_dict(world_sequence_registrations.get(token, {})).get("pending_outcomes", []))


func world_sequence_pending_owner_tokens() -> Array:
	var result: Array = []
	var tokens := world_sequence_registrations.keys()
	tokens.sort()
	for token_value in tokens:
		var token := str(token_value)
		var registration := JsonCoerceScript._copy_dict(world_sequence_registrations.get(token, {}))
		if not JsonCoerceScript._copy_array(registration.get("pending_outcomes", [])).is_empty() or not JsonCoerceScript._copy_dict(registration.get("owner_outcome_results", {})).is_empty():
			result.append(token)
	return result


func world_sequence_ack_outcome(token: String, receipt_id: String, public_result: Dictionary) -> Dictionary:
	var result := CrewWorldSequenceAdapterScript.acknowledge_outcome(current_environment, token, receipt_id, public_result)
	if bool(result.get("ok", false)) and world_sequence_registrations.has(token):
		WorldSequences.refresh_registration(self, token)
	return result


func world_sequence_consume_delivery_outcome(token: String, receipt_id: String, node_id: String = "") -> Dictionary:
	return WorldSequences.consume_delivery_outcome(self, token, receipt_id, node_id)


func _delivery_checkpoint_outcome() -> String:
	return _delivery_run_facade._delivery_checkpoint_outcome()


func scenario_sequence_is_suppressed(scenario_id: String, archetype_id: String = "") -> bool:
	var modifiers := JsonCoerceScript._copy_dict(challenge_config.get("modifiers", {}))
	if bool(modifiers.get("scenario_pins_apply_mutations", true)):
		return false
	var clean_archetype := archetype_id.strip_edges()
	if clean_archetype.is_empty():
		clean_archetype = str(current_environment.get("archetype_id", current_world_node_id())).strip_edges()
	return not clean_archetype.is_empty() and str(JsonCoerceScript._copy_dict(modifiers.get("scenario_pins", {})).get(clean_archetype, "")).strip_edges() == scenario_id.strip_edges()


func scenario_prepare_semantic_finalization() -> Dictionary:
	ScenarioSession.ensure_scenario_host_public_context(self)
	var definition := ScenarioSession.sequence_definition_readonly(self)
	if not ScenarioSequenceSchemaScript.is_sequence(definition): return {"ok": true, "inactive": true, "errors": []}
	return {"ok": true, "errors": []}


func world_sequence_prepare_semantic_finalization() -> Dictionary:
	if world_sequence_registrations.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	var node_id := str(current_environment.get("world_node_id", current_environment.get("archetype_id", current_environment.get("id", "")))).strip_edges()
	var world_instances: Variant = current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})
	for registration_value in world_sequence_registrations.values():
		var registration := JsonCoerceScript._copy_dict(registration_value)
		var lifecycle := str(registration.get("lifecycle", ""))
		var retained_cleanup := lifecycle == "cleaned" and typeof(world_instances) == TYPE_DICTIONARY and (world_instances as Dictionary).has(str(registration.get("owner_token", "")))
		if str(registration.get("node_id", "")) == node_id and (lifecycle in ["eligible", "mounted"] or retained_cleanup):
			ScenarioSession.ensure_scenario_host_public_context(self)
			return {"ok": true, "active": true, "errors": []}
	return {"ok": true, "inactive": true, "errors": []}


func world_sequence_finalize_base_semantics(interactable_records: Array, library: ContentLibrary, layout_context: Dictionary = {}) -> Dictionary:
	return ScenarioFinalizer.world_sequence_finalize_base_semantics(self, interactable_records, library, layout_context)


func scenario_finalize_installed_environment(library: ContentLibrary, layout_context: Dictionary = {}) -> Dictionary:
	return finalize_installed_scenario_in_steps.call(library, layout_context)


func finalize_installed_scenario_in_steps(library: ContentLibrary, layout_context: Dictionary = {}, frame_boundary: Signal = Signal()) -> Dictionary:
	return await ScenarioFinalizer.finalize_in_steps(self, library, layout_context, frame_boundary)


static func _scratch_scalper_legacy_rejection_errors(environment: Dictionary) -> Array:
	return JsonCoerceScript._copy_array(environment.get("_scratch_scalper_legacy_rejection_errors", []))


static func _scratch_scalper_environment(environment: Dictionary) -> bool:
	return ScenarioFinalizer.scratch_scalper_environment(environment)


static func _migrate_legacy_scratch_scalper_manifest(environment: Dictionary) -> Dictionary:
	return ScenarioFinalizer.migrate_legacy_scratch_scalper_manifest(environment)


func _resolve_scenario_layout_candidate(candidate: Dictionary, stamped_records: Array, definition: Dictionary, layout_context: Dictionary) -> Dictionary:
	return ScenarioFinalizer.resolve_scenario_layout_candidate(self, candidate, stamped_records, definition, layout_context)


func _scenario_semantic_ready() -> bool:
	return ScenarioFinalizer.semantic_ready(self)


func scenario_sequence_present() -> bool:
	if not current_environment.has("scenario_sequence_state") and not current_environment.has("scenario_sequence_pending_visit_id"):
		return false
	var definition := ScenarioSession.sequence_definition_readonly(self)
	return ScenarioSequenceSchemaScript.is_sequence(definition)


func scenario_sequence_projection() -> Dictionary:
	if not _scenario_semantic_ready(): return {}
	return ScenarioEngineScript.sequence_projection(current_environment, ScenarioSession.sequence_definition_readonly(self))


func scenario_sequence_apply_expiry_boundary(boundary: String, amount: int = 1) -> Dictionary:
	var definition := ScenarioSession.sequence_definition_readonly(self)
	if definition.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	var sequence := ScenarioSequenceSchemaScript.sequence(definition)
	var expiry_value: Variant = sequence.get("expiry", {})
	var authored_boundary := str((expiry_value as Dictionary).get("boundary", "none")) if typeof(expiry_value) == TYPE_DICTIONARY else "none"
	if authored_boundary == "none" or authored_boundary != boundary:
		return {"ok": true, "inactive": true, "errors": []}
	if not _scenario_semantic_ready(): return {"ok": false, "errors": ["Dynamic room sequence semantic records are not finalized."]}
	var candidate := current_environment.duplicate(false)
	var result := ScenarioEngineScript.sequence_apply_expiry_boundary(candidate, definition, boundary, amount)
	return _publish_scenario_membership_candidate(candidate, result, "expiry")


func scenario_sequence_command(command_id: String, idempotency_key: String, payload: Dictionary = {}, owner_namespace: String = "scenario", stable_object_id: String = "sequence", host_interaction_availability: Dictionary = {}, action_origin_owner_namespace: String = "", action_origin_stable_object_id: String = "", action_origin_receipt_key: String = "", action_origin_boundary_id: String = "", action_origin_fingerprint: String = "") -> Dictionary:
	return ScenarioSession.sequence_command(self, command_id, idempotency_key, payload, owner_namespace, stable_object_id, host_interaction_availability, action_origin_owner_namespace, action_origin_stable_object_id, action_origin_receipt_key, action_origin_boundary_id, action_origin_fingerprint)


func scenario_reenter_current(visit_id: String = "") -> Dictionary:
	var definition := ScenarioSession.sequence_definition_readonly(self)
	if definition.is_empty():
		return {"ok": false, "inactive": true, "errors": []}
	var stable_visit := visit_id.strip_edges()
	if stable_visit.is_empty():
		stable_visit = "%s:%d" % [current_world_node_id(), _crew_action_index()]
	var candidate := current_environment.duplicate(false)
	var result := ScenarioEngineScript.sequence_reentry(candidate, definition, stable_visit)
	return _publish_scenario_membership_candidate(candidate, result, "reentry")


func scenario_drain_transitions(reduced_motion: bool = false) -> Dictionary:
	return ScenarioSession.drain_transitions(self, reduced_motion)


func scenario_drain_event_requests() -> Dictionary:
	var definition := ScenarioSession.sequence_definition_readonly(self)
	if definition.is_empty():
		return {"ok": false, "inactive": true, "requests": [], "errors": []}
	var result := ScenarioEngineScript.drain_sequence_event_requests(current_environment, definition)
	if bool(result.get("ok", false)) and not JsonCoerceScript._copy_array(result.get("requests", [])).is_empty():
		publish_room_presentation()
	return result


func migrate_legacy_scenario_sequences() -> Dictionary:
	return ScenarioSession.migrate_legacy_scenario_sequences_steps.call(self)


func scenario_enqueue_fact(fact_type: String, producer: String, payload: Dictionary = {}, fact_id: String = "", node_id: String = "") -> Dictionary:
	return ScenarioSession.enqueue_fact(self, fact_type, producer, payload, fact_id, node_id)


func scenario_flush_facts(boundary_serial: int = -1) -> Dictionary:
	return ScenarioSession.flush_facts(self, boundary_serial)


func scenario_publish_game_result(result: Dictionary, deltas: Dictionary) -> void:
	var game_id := str(result.get("game_id", "")).strip_edges()
	if game_id.is_empty():
		return
	scenario_enqueue_fact("game_result", "game", {
		"game_id": game_id,
		"action_id": str(result.get("action_id", "")),
		"won": bool(result.get("won", false)),
		"ended": bool(deltas.get("ended", result.get("ended", false))),
		"bankroll_delta": int(deltas.get("bankroll_delta", 0)),
		"chips_delta": int(deltas.get("chips_delta", 0)),
		"applied_heat_delta": int(deltas.get("suspicion_delta", 0)),
	})


func scenario_publish_event_result(result: Dictionary) -> void:
	ScenarioSession.publish_event_result(self, result)


func _scenario_observes_event_result(event_id: String) -> bool:
	return ScenarioSession.observes_event_result(self, event_id)


func scenario_publish_service_result(kind: String, hook_id: String, result: Dictionary) -> void:
	scenario_enqueue_fact("service_result", "service", {
		"kind": kind,
		"service_id": hook_id,
		"ok": bool(result.get("ok", false)),
		"action_id": str(result.get("action_id", "")),
	})


func scenario_publish_travel(fact_type: String, source_id: String, target_id: String, travel_kind: String = "world") -> Dictionary:
	if not ["travel_departed", "travel_arrived"].has(fact_type):
		return {"ok": false, "errors": ["Scenario travel fact type is unregistered."]}
	var definition := ScenarioSession.sequence_definition_readonly(self)
	if ScenarioSequenceSchemaScript.is_sequence(definition):
		var state := ScenarioEngineScript.ensure_sequence_state(current_environment.duplicate(true), definition)
		if not state.is_empty() and str(state.get("status", "")) != ScenarioSequenceRuntimeScript.STATUS_ACTIVE:
			return {"ok": true, "inactive": true, "errors": []}
	var result := scenario_enqueue_fact(fact_type, "travel", {"source_id": source_id, "target_id": target_id, "travel_kind": travel_kind})
	if bool(result.get("inactive", false)):
		return {"ok": true, "inactive": true, "errors": []}
	return result


func _scenario_publish_crew_change(member_id: String, change: String, value: Variant) -> void:
	scenario_enqueue_fact("crew_changed", "crew", {"member_id": member_id, "change": change, "value": value})


func _scenario_publish_crew_job(job: Dictionary) -> void:
	if job.is_empty():
		return
	scenario_enqueue_fact("crew_job_changed", "crew", {"job_id": str(job.get("id", "")), "definition_id": str(job.get("definition_id", "")), "member_id": str(job.get("member_id", "")), "status": str(job.get("status", "")), "outcome": str(job.get("outcome", ""))})


func recent_scenario_ids(archetype_id: String) -> Array:
	var value: Variant = scenario_recent_by_archetype.get(archetype_id, [])
	return (value as Array).duplicate(false) if typeof(value) == TYPE_ARRAY else []


func remember_scenario_selection(archetype_id: String, scenario_id: String) -> void:
	var clean_archetype := archetype_id.strip_edges()
	var clean_scenario := scenario_id.strip_edges()
	if clean_archetype.is_empty() or clean_scenario.is_empty():
		return
	var recent := recent_scenario_ids(clean_archetype)
	recent.push_front(clean_scenario)
	while recent.size() > 3:
		recent.pop_back()
	scenario_recent_by_archetype[clean_archetype] = recent


func environment_situation_cycle(node_id: String) -> Dictionary:
	var clean_node := node_id.strip_edges()
	var value: Variant = environment_situation_cycles_by_node.get(clean_node, {})
	return (value as Dictionary).duplicate(false) if typeof(value) == TYPE_DICTIONARY else {}


func remember_environment_situation_cycle(node_id: String, cycle_id: String, scenario_id: String) -> void:
	var clean_node := node_id.strip_edges()
	var clean_cycle := cycle_id.strip_edges()
	if clean_node.is_empty() or clean_cycle.is_empty():
		return
	var record := environment_situation_cycle(clean_node).duplicate(true)
	record["cycle_id"] = clean_cycle
	record["scenario_id"] = scenario_id.strip_edges()
	environment_situation_cycles_by_node[clean_node] = record


func is_layered_environment(environment: Dictionary = {}) -> bool:
	var source := current_environment if environment.is_empty() else environment
	return int(source.get("environment_layer_schema_version", 0)) > 0 \
		and not str(source.get("current_layer_id", "")).strip_edges().is_empty()


func environment_layer_access_status(target_layer_id: String) -> Dictionary:
	var target_id := target_layer_id.strip_edges()
	if not is_layered_environment() or not JsonCoerceScript._string_array(JsonCoerceScript._copy_array(current_environment.get("layer_ids", []))).has(target_id):
		return {"available": false, "hidden": true, "reason": "That room is not part of this venue."}
	if target_id == str(current_environment.get("current_layer_id", "")):
		return {"available": false, "hidden": true, "reason": "You are already here."}
	var transition: Dictionary = {}
	for transition_value in JsonCoerceScript._copy_array(current_environment.get("layer_transitions", [])):
		if typeof(transition_value) == TYPE_DICTIONARY and str((transition_value as Dictionary).get("target_layer_id", "")) == target_id:
			transition = (transition_value as Dictionary).duplicate(true)
			break
	if transition.is_empty():
		return {"available": false, "hidden": true, "reason": "There is no door that way."}
	var discovery := JsonCoerceScript._copy_dict(current_environment.get("layer_discovery", {}))
	var already_discovered := bool(discovery.get(target_id, false))
	if already_discovered and not bool(transition.get("requires_current_access", false)) or not bool(transition.get("requires_discovered", false)) and JsonCoerceScript._copy_array(transition.get("access_paths", [])).is_empty():
		return {"available": true, "hidden": false, "access_method": "discovered" if already_discovered else "open", "discover_on_enter": false}
	for path_value in JsonCoerceScript._copy_array(transition.get("access_paths", [])):
		if typeof(path_value) != TYPE_DICTIONARY:
			continue
		var path: Dictionary = path_value
		if not _environment_layer_access_path_allows(path, discovery, target_id):
			continue
		return {
			"available": true,
			"hidden": false,
			"access_method": str(path.get("method", "access")),
			"discover_on_enter": not already_discovered,
		}
	var hidden := bool(transition.get("hidden_until_available", false))
	return {
		"available": false,
		"hidden": hidden,
		"locked": not hidden,
		"reason": str(transition.get("locked_reason", "The door stays shut.")),
	}


func discover_environment_layer(layer_id: String, method: String = "discovery") -> bool:
	var clean_id := layer_id.strip_edges()
	if not is_layered_environment() or not JsonCoerceScript._string_array(JsonCoerceScript._copy_array(current_environment.get("layer_ids", []))).has(clean_id):
		return false
	var discovery := JsonCoerceScript._copy_dict(current_environment.get("layer_discovery", {}))
	var was_discovered := bool(discovery.get(clean_id, false))
	discovery[clean_id] = true
	current_environment["layer_discovery"] = discovery
	var states := JsonCoerceScript._copy_dict(current_environment.get("layer_states", {}))
	for state_id_value in states.keys():
		var state := JsonCoerceScript._copy_dict(states.get(state_id_value, {}))
		state["layer_discovery"] = discovery.duplicate(true)
		states[state_id_value] = state
	current_environment["layer_states"] = states
	if not was_discovered:
		log_story({
			"type": "environment_layer_discovered",
			"environment_id": str(current_environment.get("id", "")),
			"environment_archetype_id": str(current_environment.get("archetype_id", "")),
			"layer": clean_id,
			"method": method.strip_edges(),
			"message": "A room inside the venue opens.",
		})
	return true


func store_current_environment_layer_state() -> void:
	if not is_layered_environment():
		return
	var reconciled := reconcile_environment_object_membership(current_environment)
	if not bool(reconciled.get("ok", false)):
		return
	_store_current_environment_layer_state_reconciled()


func _store_current_environment_layer_state_reconciled() -> void:
	var current_id := str(current_environment.get("current_layer_id", "")).strip_edges()
	var states := JsonCoerceScript._copy_dict(current_environment.get("layer_states", {}))
	var body := current_environment.duplicate(true)
	body.erase("layer_states")
	body.erase("active_game_id")
	_strip_scenario_semantic_ephemera(body)
	states[current_id] = body
	current_environment["layer_states"] = states


func environment_layer_state(layer_id: String) -> Dictionary:
	if not is_layered_environment():
		return {}
	store_current_environment_layer_state()
	return JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(current_environment.get("layer_states", {})).get(layer_id.strip_edges(), {}))


func install_environment_layer_state(layer_id: String, layer_state: Dictionary, library: ContentLibrary = null) -> bool:
	var target_id := layer_id.strip_edges()
	if not is_layered_environment() or layer_state.is_empty():
		return false
	store_current_environment_layer_state()
	var source := current_environment
	var states := JsonCoerceScript._copy_dict(source.get("layer_states", {}))
	var target := layer_state.duplicate(true)
	for key in ["environment_layer_schema_version", "default_layer_id", "layer_ids", "layer_discovery"]:
		target[key] = source.get(key)
	target["current_layer_id"] = target_id
	target["layer_states"] = states
	target["world_node_id"] = str(source.get("world_node_id", source.get("archetype_id", "")))
	target["world_map_travel"] = bool(source.get("world_map_travel", false))
	target["display_name"] = str(source.get("display_name", target.get("display_name", "")))
	target["turns"] = int(source.get("turns", target.get("turns", 0)))
	for clock_key in ["entered_game_clock_minutes", "departed_game_clock_minutes", "environment_visit_id", "night_instance_id", "context_instance_id", "environment_situation_cycle_id"]:
		if source.has(clock_key):
			target[clock_key] = source.get(clock_key)
	var scenario_state := ScenarioEngineScript.normalize_state(source.get("scenario_state", {}))
	if not scenario_state.is_empty():
		ScenarioEngineScript.reconcile_environment(target, scenario_state)
	current_environment = SaveNormalization.normalize_environment(target)
	if not scenario_state.is_empty() and not ScenarioEngineScript.state_targets_environment(scenario_state, current_environment):
		# Refresh room projections from older saves.
		ScenarioEngineScript.deactivate_environment_sequence_projection(current_environment)
	else:
		ScenarioEngineScript.migrate_environment_sequence(
			current_environment,
			{},
			"%d:layer:%s:%s" % [seed_value, str(current_environment.get("world_node_id", current_environment.get("archetype_id", ""))), target_id]
		)
		if ScenarioSequenceSchemaScript.is_sequence(ScenarioSession.sequence_definition_readonly(self)):
			ScenarioSession.ensure_scenario_host_public_context(self)
			current_environment["scenario_sequence_pending_visit_id"] = str(current_environment.get("environment_visit_id", ""))
	CharacterChainModelScript.apply_to_environment(self, current_environment, library)
	reconcile_current_environment_object_manifest(true)
	return true


func _environment_layer_access_path_allows(path: Dictionary, discovery: Dictionary, target_id: String) -> bool:
	if bool(path.get("requires_discovered", false)) and not bool(discovery.get(target_id, false)):
		return false
	var minimum_rank := str(path.get("min_crew_rank", "")).strip_edges()
	if not minimum_rank.is_empty():
		var rank_ids := CrewStateModelScript.RANK_IDS
		if not rank_ids.has(minimum_rank) or rank_ids.find(str(crew_standing().get("rank", "stranger"))) < rank_ids.find(minimum_rank):
			return false
	for flag_id in JsonCoerceScript._string_array(JsonCoerceScript._copy_array(path.get("flags_all", []))):
		if not _environment_layer_flag_truthy(flag_id):
			return false
	var flags_any := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(path.get("flags_any", [])))
	if not flags_any.is_empty():
		var found := false
		for flag_id in flags_any:
			if _environment_layer_flag_truthy(flag_id):
				found = true
				break
		if not found:
			return false
	return true


func _environment_layer_flag_truthy(flag_id: String) -> bool:
	var value: Variant = story_flags.get(flag_id, narrative_flags.get(flag_id, false))
	return bool(value) if typeof(value) == TYPE_BOOL else int(value) != 0 if typeof(value) == TYPE_INT else not str(value).strip_edges().is_empty()


func store_current_world_node_environment() -> void:
	prepare_current_environment_object_membership_for_publication()


func store_grand_casino_room_environment(environment: Dictionary) -> void:
	if not _is_grand_casino_environment(environment):
		return
	var reconciled := reconcile_environment_object_membership(environment)
	if not bool(reconciled.get("ok", false)):
		return
	_store_grand_casino_room_environment_reconciled(environment)


func _store_grand_casino_room_environment_reconciled(environment: Dictionary) -> void:
	var archetype_id := str(environment.get("archetype_id", GRAND_CASINO_ARCHETYPE_ID)).strip_edges()
	if not GRAND_CASINO_ARCHETYPE_IDS.has(archetype_id):
		return
	grand_casino_room_states[archetype_id] = environment


func grand_casino_room_environment(archetype_id: String) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_room_environment(archetype_id)


func peek_grand_casino_room_environment(archetype_id: String) -> Dictionary:
	var room: Variant = grand_casino_room_states.get(archetype_id.strip_edges(), {})
	return room as Dictionary if typeof(room) == TYPE_DICTIONARY else {}


func grand_casino_room_access_status(target_archetype_id: String, high_limit_buy_in: int = 60) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_room_access_status(target_archetype_id, high_limit_buy_in)


func enter_world_node_in_steps(node_id: String, environment_data: Dictionary, frame_boundary: Signal = Signal()) -> void:
	if world_map.is_empty() or node_id.strip_edges().is_empty():
		return
	var stored := await RoomStorage.project_in_steps(environment_data, true, false, {}, frame_boundary)
	world_map = WorldMap.enter_runtime_node(world_map, node_id, stored)
	_reconcile_tier_two_casino_spawn_eligibility()
	TownGeneration.apply_sweep_generation_context(self, current_environment)
	PoliceEncounter.check_police_sweep_boundary(self)


func _reconcile_tier_two_casino_spawn_eligibility() -> void:
	if world_map.is_empty():
		return
	var nodes_value: Variant = world_map.get("nodes", [])
	if typeof(nodes_value) != TYPE_ARRAY:
		return
	var visited_tier_one_casino_ids: Array = []
	var tier_two_casino_ids: Array = []
	var underground_visited := false
	var every_tier_two_casino_spawn_enabled := true
	for node_value in nodes_value as Array:
		if typeof(node_value) != TYPE_DICTIONARY:
			continue
		var node: Dictionary = node_value
		var node_id := str(node.get("id", "")).strip_edges()
		var node_kind := str(node.get("kind", "")).strip_edges().to_lower()
		var node_tier := maxi(1, int(node.get("tier", 1)))
		var visited := str(node.get("state", WorldMap.STATE_HIDDEN)) == WorldMap.STATE_VISITED
		if visited and node_tier == 1 and node_kind == "casino" and not visited_tier_one_casino_ids.has(node_id):
			visited_tier_one_casino_ids.append(node_id)
		if visited and node_id == TIER_TWO_UNDERGROUND_SOURCE_ID:
			underground_visited = true
		if node_tier == 2 and node_kind == "casino":
			tier_two_casino_ids.append(node_id)
			if not bool(node.get("route_spawn_open", false)):
				every_tier_two_casino_spawn_enabled = false
	if tier_two_casino_ids.is_empty():
		return
	var threshold_met := underground_visited or visited_tier_one_casino_ids.size() >= TIER_TWO_REQUIRED_TIER_ONE_CASINO_VISITS
	if not threshold_met:
		return
	if not every_tier_two_casino_spawn_enabled:
		world_map = WorldMap.enable_node_spawns(world_map, tier_two_casino_ids)
	var qualifying_visited_ids := visited_tier_one_casino_ids.duplicate()
	if underground_visited and not qualifying_visited_ids.has(TIER_TWO_UNDERGROUND_SOURCE_ID):
		qualifying_visited_ids.append(TIER_TWO_UNDERGROUND_SOURCE_ID)
	world_map = WorldMap.discover_spawn_open_neighbors(world_map, qualifying_visited_ids, tier_two_casino_ids)
	narrative_flags[TIER_TWO_LOCATION_SPAWN_FLAG] = true
	narrative_flags[TIER_TWO_LOCATION_SPAWN_REASON_FLAG] = "underground_visit" if underground_visited else "two_tier_one_casinos"
	narrative_flags[TIER_TWO_LOCATION_SPAWN_VISITS_FLAG] = visited_tier_one_casino_ids.duplicate()


func environment_travel_count() -> int:
	return maxi(0, environment_history_archive_count) + environment_history.size()


func acknowledge_travel_journey_receipt(journey_id: String) -> bool:
	if travel_journey_receipt.is_empty() or journey_id.is_empty() \
			or typeof(travel_journey_receipt.get("journey_id")) != TYPE_STRING \
			or travel_journey_receipt.get("journey_id") != journey_id \
			or typeof(travel_journey_receipt.get("commit_status")) != TYPE_STRING \
			or travel_journey_receipt.get("commit_status") != "committed":
		return false
	var acknowledged := travel_journey_receipt.duplicate(true)
	acknowledged["receipt_pending"] = false
	travel_journey_receipt = acknowledged
	return true


func story_log_entry_count() -> int:
	return maxi(0, story_log_archive_count) + story_log.size()


func change_bankroll(delta: int, defer_bankroll_zero: bool = false) -> void:
	_begin_money_change_batch()
	bankroll += delta
	_refresh_economy(defer_bankroll_zero)
	_end_money_change_batch()


func money_revision() -> int:
	return _money_revision


func _mark_money_changed() -> void:
	if _money_change_batch_depth > 0:
		_money_change_batch_dirty = true
		return
	_money_revision += 1
	money_changed.emit(_money_revision)


func _begin_money_change_batch() -> void:
	_money_change_batch_depth += 1


func _end_money_change_batch() -> void:
	_money_change_batch_depth = maxi(0, _money_change_batch_depth - 1)
	if _money_change_batch_depth == 0 and _money_change_batch_dirty:
		_money_change_batch_dirty = false
		_money_revision += 1
		money_changed.emit(_money_revision)


func grand_casino_table_uses_chips(game_id: String, environment: Dictionary = {}) -> bool:
	return _grand_casino_run_facade.grand_casino_table_uses_chips(game_id, environment)


func grand_casino_game_uses_chips(game_id: String, environment: Dictionary = {}) -> bool:
	return _grand_casino_run_facade.grand_casino_game_uses_chips(game_id, environment)


func wager_balance_for_game(game_id: String, environment: Dictionary = {}) -> int:
	return bankroll + grand_casino_chips if grand_casino_game_uses_chips(game_id, environment) else bankroll


func wager_capacity_for_game(game_id: String, environment: Dictionary = {}) -> int:
	return bankroll + grand_casino_chips if grand_casino_game_uses_chips(game_id, environment) else bankroll


func preview_grand_casino_wager_funding(game_id: String, wager_amount: int, environment: Dictionary = {}) -> Dictionary:
	return CasinoFinance.preview_wager_funding(self, game_id, wager_amount, environment)


func fund_grand_casino_wager(game_id: String, wager_amount: int, environment: Dictionary = {}) -> Dictionary:
	return CasinoFinance.fund_wager(self, game_id, wager_amount, environment)


func grand_casino_total_money() -> int:
	return _grand_casino_run_facade.grand_casino_total_money()


func has_liquid_run_funds() -> bool:
	return bankroll > 0 or (_is_grand_casino_environment(current_environment) and grand_casino_chips > 0) \
		or has_active_back_room_showdown()


func has_active_back_room_showdown() -> bool:
	return current_environment.get("archetype_id") == GRAND_CASINO_BACK_ROOM_ARCHETYPE_ID \
		and bool(narrative_flags.get("grand_casino_showdown_active", false))


func has_working_craps_wagers() -> bool:
	if _environment_has_working_craps_wagers(current_environment):
		return true
	if not _is_grand_casino_environment(current_environment):
		return false
	var current_room_id := str(current_environment.get("archetype_id", current_environment.get("id", "")))
	for room_id in grand_casino_room_states:
		if str(room_id) == current_room_id:
			continue
		var room_value: Variant = grand_casino_room_states.get(room_id)
		if typeof(room_value) == TYPE_DICTIONARY and _environment_has_working_craps_wagers(room_value):
			return true
	return false


func _environment_has_working_craps_wagers(environment: Dictionary) -> bool:
	var states_value: Variant = environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		return false
	var table_value: Variant = (states_value as Dictionary).get("craps", {})
	if typeof(table_value) != TYPE_DICTIONARY:
		return false
	return CrapsRulesScript.working_wager_total((table_value as Dictionary).get("working_bets", {})) > 0


func grand_casino_chip_exchange_rate() -> int:
	return _grand_casino_run_facade.grand_casino_chip_exchange_rate()


func buy_grand_casino_chips(chip_amount: int, cash_rate: int = 1) -> Dictionary:
	return _grand_casino_run_facade.buy_grand_casino_chips(chip_amount, cash_rate)


func grand_casino_chip_cashout_block_reason() -> String:
	if str(current_environment.get("archetype_id", "")) != GRAND_CASINO_CAGE_ARCHETYPE_ID:
		return "Chip redemption is available at Linda's Cage counter."
	if bool(narrative_flags.get("grand_casino_walked_with_chips", false)):
		return "Rourke closed the Cage account after the door found you."
	if bool(narrative_flags.get("grand_casino_showdown_active", false)) and str(narrative_flags.get("grand_casino_duel_outcome", "")) != GrandCasinoDuelModelScript.OUTCOME_WALK_OUT_CLEAN:
		return "The Cage goes quiet while Rourke deals."
	return ""


func cash_out_grand_casino_chips(chip_amount: int = -1, cash_rate: int = 1) -> Dictionary:
	var block_reason := grand_casino_chip_cashout_block_reason()
	if not block_reason.is_empty():
		return {"ok": false, "message": block_reason}
	return CasinoFinance.settle_chip_cashout(self, chip_amount, cash_rate)


func grand_casino_atm_debt() -> int:
	return _grand_casino_run_facade.grand_casino_atm_debt()


func grand_casino_atm_debt_entry() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_atm_debt_entry()


func grand_casino_atm_status() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_atm_status()


func borrow_from_grand_casino_atm(amount: int) -> Dictionary:
	return CasinoFinance.borrow_from_atm(self, amount)


func repay_grand_casino_atm_debt(amount: int = -1) -> Dictionary:
	return CasinoFinance.repay_atm_debt(self, amount)


func grand_casino_atm_pending_interest_notifications() -> Array:
	return _grand_casino_run_facade.grand_casino_atm_pending_interest_notifications()


func consume_grand_casino_atm_interest_notifications() -> Array:
	var result := grand_casino_atm_interest_notifications.duplicate(true)
	grand_casino_atm_interest_notifications.clear()
	return result


func grand_casino_players_card_comp_result(comp_id: String) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_players_card_comp_result(comp_id)


func route_grand_casino_game_currency(result: Dictionary, deltas: Dictionary) -> Dictionary:
	return CasinoFinance.route_game_currency(self, result, deltas)


func consume_blackjack_authority_result_receipt(result: Dictionary, trusted_result_fingerprint: String = "") -> bool:
	var game_id := str(result.get("game_id", result.get("source_id", "")))
	if game_id.is_empty():
		return false
	if typeof(result.get("blackjack_host_apply_receipt", null)) != TYPE_DICTIONARY:
		return false
	var receipt: Dictionary = result.get("blackjack_host_apply_receipt", {})
	var game_states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var verified_result_fingerprint := trusted_result_fingerprint
	if verified_result_fingerprint.is_empty():
		verified_result_fingerprint = BlackjackActionAuthorityScript.result_fingerprint(result)
	var matching_state_keys: Array = []
	for state_key_value in game_states.keys():
		var state_key := str(state_key_value)
		if state_key != game_id and not state_key.begins_with("%s:" % game_id):
			continue
		var table_value: Variant = game_states.get(state_key_value)
		if typeof(table_value) != TYPE_DICTIONARY:
			continue
		var candidate_table: Dictionary = table_value
		var pending: Variant = candidate_table.get("_blackjack_pending_apply_receipt", null)
		var binding := action_authority_table_binding(state_key, current_environment)
		if BlackjackActionAuthorityScript.valid_receipt_with_result_fingerprint(receipt, pending, binding, verified_result_fingerprint):
			matching_state_keys.append(state_key)
	if matching_state_keys.size() != 1:
		return false
	var matched_state_key := str(matching_state_keys[0])
	var table: Dictionary = game_states.get(matched_state_key, {})
	table.erase("_blackjack_pending_apply_receipt")
	game_states[matched_state_key] = table
	current_environment["game_states"] = game_states
	return true


func active_player_count_status() -> Dictionary:
	var status := {
		"active": false,
		"reason": "Come back when you're actually counting.",
		"state_key": "",
		"recorded_running_count": 0,
		"shoe_generation": 0,
	}
	var states_value: Variant = current_environment.get("game_states", {})
	if typeof(states_value) != TYPE_DICTIONARY:
		return status
	var game_states := states_value as Dictionary
	var state_keys: Array = game_states.keys()
	state_keys.sort()
	for state_key_value in state_keys:
		var state_key := str(state_key_value)
		if state_key != "blackjack" and not state_key.begins_with("blackjack:"):
			continue
		var table_value: Variant = game_states.get(state_key_value)
		if typeof(table_value) != TYPE_DICTIONARY:
			continue
		var table := table_value as Dictionary
		if not bool(table.get("counting_enabled", false)):
			continue
		var shoe_generation := maxi(1, int(table.get("shoe_generation", 1)))
		var recorded_generation := int(table.get("recorded_count_shoe_generation", 0))
		var shoe_value: Variant = table.get("shoe", [])
		var shoe_size := (shoe_value as Array).size() if typeof(shoe_value) == TYPE_ARRAY else 0
		var shoe_remaining := int(table.get("shoe_remaining", shoe_size))
		if shoe_remaining <= 0 or recorded_generation != shoe_generation:
			continue
		status["active"] = true
		status["reason"] = ""
		status["state_key"] = state_key
		status["recorded_running_count"] = int(table.get("recorded_running_count", 0))
		status["shoe_generation"] = shoe_generation
		return status
	return status


func blackjack_authority_checkpoint_fingerprint() -> String:
	return GameRitualRuntimeScript.canonical_fingerprint({
		"bankroll": bankroll,
		"grand_casino_chips": grand_casino_chips,
		"rng_seed": rng_seed,
		"rng_state": rng_state,
	})


func action_authority_checkpoint_fingerprint() -> String:
	return blackjack_authority_checkpoint_fingerprint()


func _blackjack_checkpoint_before_external_event() -> String:
	var value: Variant = current_environment.get("game_states", {})
	if typeof(value) != TYPE_DICTIONARY: return ""
	var states: Dictionary = value
	for key in states:
		if (str(key) == "blackjack" or str(key).begins_with("blackjack:")) and typeof(states[key]) == TYPE_DICTIONARY and (states[key] as Dictionary).has(BlackjackActionAuthorityScript.LEDGER_KEY):
			return action_authority_checkpoint_fingerprint()
	return ""


func _rebind_blackjack_checkpoint_after_external_event(previous_checkpoint: String) -> void:
	if previous_checkpoint.is_empty(): return
	var checkpoint := action_authority_checkpoint_fingerprint()
	if checkpoint == previous_checkpoint: return
	var value: Variant = current_environment.get("game_states", {})
	if typeof(value) != TYPE_DICTIONARY: return
	var states: Dictionary = (value as Dictionary).duplicate(false)
	for key in states:
		if str(key) != "blackjack" and not str(key).begins_with("blackjack:"): continue
		if typeof(states[key]) != TYPE_DICTIONARY: continue
		var table: Dictionary = states[key]
		var ledger := BlackjackActionAuthorityScript.validate_persisted_ledger(table.get(BlackjackActionAuthorityScript.LEDGER_KEY), action_authority_table_binding(str(key), current_environment), previous_checkpoint)
		if ledger.is_empty(): continue
		ledger["checkpoint_fingerprint"] = checkpoint
		var next_table := table.duplicate(false)
		next_table[BlackjackActionAuthorityScript.LEDGER_KEY] = ledger
		states[key] = next_table
	current_environment["game_states"] = states


func _reconcile_blackjack_authority_restore() -> void:
	if current_environment.is_empty():
		return
	var game_states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	for game_id_value in game_states.keys():
		var game_id := str(game_id_value)
		if typeof(game_states.get(game_id, null)) != TYPE_DICTIONARY:
			continue
		var table: Dictionary = (game_states.get(game_id, {}) as Dictionary).duplicate(true)
		if not table.has(BlackjackActionAuthorityScript.LEDGER_KEY):
			continue
		var binding := action_authority_table_binding(game_id, current_environment)
		var ledger := BlackjackActionAuthorityScript.validate_persisted_ledger(
			table.get(BlackjackActionAuthorityScript.LEDGER_KEY),
			binding,
			blackjack_authority_checkpoint_fingerprint()
		)
		if ledger.is_empty():
			table.erase(BlackjackActionAuthorityScript.LEDGER_KEY)
		else:
			table[BlackjackActionAuthorityScript.LEDGER_KEY] = ledger
		game_states[game_id] = table
	current_environment["game_states"] = game_states


func restored_surface_clock_msec() -> int:
	var checkpoint := surface_clock_checkpoint_msec
	var game_states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	for state_key in game_states:
		if typeof(game_states[state_key]) != TYPE_DICTIONARY:
			continue
		var table: Dictionary = game_states[state_key]
		if not table.has(BlackjackActionAuthorityScript.LEDGER_KEY):
			continue
		var ledger := BlackjackActionAuthorityScript.validate_persisted_ledger_cow(
			table[BlackjackActionAuthorityScript.LEDGER_KEY],
			action_authority_table_binding(str(state_key), current_environment),
			blackjack_authority_checkpoint_fingerprint()
		)
		if not ledger.is_empty():
			checkpoint = maxi(checkpoint, int((ledger.get("session", {}) as Dictionary).get("surface_time_msec", -1)))
	return checkpoint


func _grand_casino_result_wager_funding_amount(result: Dictionary, bankroll_delta: int) -> int:
	return _grand_casino_run_facade._grand_casino_result_wager_funding_amount(result, bankroll_delta)


func change_grand_casino_chips(delta: int, defer_zero: bool = false) -> void:
	grand_casino_chips = maxi(0, grand_casino_chips + delta)
	_refresh_economy(defer_zero)


func challenge_modifiers() -> Dictionary:
	return JsonCoerceScript._copy_dict(challenge_config.get("modifiers", {}))


func challenge_completion_flag() -> String:
	return str(challenge_config.get("completion_flag", "")).strip_edges()


func is_tutorial_run() -> bool:
	return bool(challenge_config.get("tutorial", false)) or bool(challenge_modifiers().get("tutorial_run", false))


func tutorial_main_floor_only() -> bool:
	return is_tutorial_run() and bool(challenge_modifiers().get("tutorial_main_floor_only", false))


func excludes_profile_stats() -> bool:
	return bool(challenge_config.get("exclude_profile_stats", false)) or is_tutorial_run()


func meta_collection_enabled_for_run() -> bool:
	return meta_collection_enabled_for_state(challenge_config, run_status, narrative_flags)


static func meta_collection_enabled_for_state(config: Dictionary, status: String, flags: Dictionary) -> bool:
	var mode := str(config.get("mode", "standard")).strip_edges().to_lower()
	if mode != "standard":
		return false
	if not str(config.get("completion_flag", "")).strip_edges().is_empty():
		return false
	var modifiers := JsonCoerceScript._copy_dict(config.get("modifiers", {}))
	if bool(modifiers.get("meta_collection_enabled", false)):
		return true
	return is_night_bus_victory(status, flags)


static func is_night_bus_victory(status: String, flags: Dictionary) -> bool:
	return status == RUN_STATUS_ENDED and bool(flags.get("demo_victory", false)) \
		and not str(flags.get("environment_real_run_start", "")).is_empty() \
		and str(flags.get("demo_victory_route", "")) in [GRAND_CASINO_HIGH_ROLLER_EVENT_ID, GRAND_CASINO_SHOWDOWN_ROUTE]


func grand_casino_prestige_status() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_prestige_status()


func challenge_cheat_actions_disabled() -> bool:
	return bool(challenge_modifiers().get("disable_cheat_actions", false))


func challenge_service_category_blocked(category: String) -> bool:
	var normalized_category := category.strip_edges().to_lower()
	if normalized_category.is_empty():
		return false
	for blocked_value in JsonCoerceScript._copy_array(challenge_modifiers().get("blocked_service_categories", [])):
		if str(blocked_value).strip_edges().to_lower() == normalized_category:
			return true
	return false


func challenge_service_cost_multiplier(service_data: Dictionary) -> float:
	var category := str(service_data.get("category", "")).strip_edges().to_lower()
	if category.is_empty():
		return 1.0
	var modifiers := challenge_modifiers()
	var multipliers := JsonCoerceScript._copy_dict(modifiers.get("service_cost_multipliers", {}))
	if not multipliers.has(category):
		return 1.0
	return maxf(0.0, float(multipliers.get(category, 1.0)))


func _apply_starting_challenge_modifiers() -> void:
	var modifiers := challenge_modifiers()
	if modifiers.is_empty():
		return
	if bool(modifiers.get("grand_casino_prestige", false)):
		narrative_flags["grand_casino_prestige_run"] = true
		narrative_flags["grand_casino_prestige_card_instance_ids"] = JsonCoerceScript._copy_array(modifiers.get("grand_casino_prestige_card_instance_ids", []))
	if modifiers.has("starting_bankroll"):
		bankroll = maxi(1, int(modifiers.get("starting_bankroll", DEFAULT_BANKROLL)))
	if modifiers.has("starting_bankroll_delta"):
		bankroll = maxi(1, bankroll + int(modifiers.get("starting_bankroll_delta", 0)))
	change_baseline_luck(int(modifiers.get("baseline_luck_delta", 0)))
	var starting_heat := clampi(int(modifiers.get("starting_heat", 0)), 0, 100)
	if starting_heat > 0:
		suspicion["level"] = starting_heat
		suspicion["cues"] = [{
			"id": "challenge_start_heat",
			"amount": starting_heat,
			"base_amount": starting_heat,
			"alcohol_heat_multiplier": 1.0,
			"visibility": "challenge",
			"revealed_meter": true,
			"context": {
				"challenge_id": str(challenge_config.get("id", "")),
			},
		}]
		SecurityPressure.record_heat_history(self, false)
	for debt_value in JsonCoerceScript._copy_array(modifiers.get("starting_debt", [])):
		if typeof(debt_value) == TYPE_DICTIONARY:
			add_debt(debt_value)
	_refresh_economy()


func begin_deferred_bankroll_zero_resolution() -> void:
	defer_next_bankroll_zero_failure = true


func clear_deferred_bankroll_zero_resolution() -> void:
	defer_next_bankroll_zero_failure = false


func record_bar_bottle_drops(count: int) -> int:
	var applied := 0
	for _bottle in range(count):
		applied += add_suspicion(BAR_BOTTLE_DROP_CUE, 3)
	return applied


func add_suspicion(cue_id: String, amount: int, visibility: String = "behavior", revealed_meter: bool = false, context: Dictionary = {}, defer_bankroll_zero: bool = false) -> int:
	return SecurityPressure.add_suspicion(self, cue_id, amount, visibility, revealed_meter, context, defer_bankroll_zero)


func consume_tutorial_heat_intervention() -> Dictionary:
	var pending: Dictionary = narrative_flags.get("tutorial_heat_intervention_pending", {}) if typeof(narrative_flags.get("tutorial_heat_intervention_pending", {})) == TYPE_DICTIONARY else {}
	if pending.is_empty():
		return {}
	narrative_flags.erase("tutorial_heat_intervention_pending")
	return pending.duplicate(true)


func suspicion_level() -> int:
	return clampi(int(suspicion.get("level", 0)), 0, TUTORIAL_HEAT_CEILING if is_tutorial_run() else 100)


func suspicion_location_id_for_environment_id(environment_id: String) -> String:
	return SecurityPressure.suspicion_location_id_from_context(self, {"environment_id": environment_id})


func suspicion_level_for_environment_id(environment_id: String) -> int:
	var location_id := suspicion_location_id_for_environment_id(environment_id)
	if location_id.is_empty():
		return suspicion_level()
	var levels := SecurityPressure.local_suspicion_levels(self)
	if levels.has(location_id):
		return clampi(int(levels.get(location_id, 0)), 0, TUTORIAL_HEAT_CEILING if is_tutorial_run() else 100)
	if location_id == current_suspicion_location_id():
		return suspicion_level()
	return 0


func security_pressure_label() -> String:
	return SecurityPressure.security_pressure_label(self)


func security_pressure_summary() -> String:
	var label := security_pressure_label()
	if label == "quiet":
		return "The room feels quiet for now."
	if suspicion_level() >= 85:
		return "%s; one more risky move can end the run." % label.capitalize()
	if suspicion_level() >= 65:
		return "%s; risky moves now bring shakedown costs." % label.capitalize()
	return "%s; risky moves draw more heat." % label.capitalize()


func drink_alcohol(amount: int) -> void:
	amount = maxi(0, amount)
	if amount <= 0:
		return
	Alcohol.queue_drunk_absorption(self, amount)
	change_alcoholic(amount)


func change_drunk(delta: int) -> void:
	if delta == 0:
		return
	if delta < 0 and has_pending_drunk_absorption():
		return
	Alcohol.set_drunk_level(self, drunk_level + delta)


func change_pending_drunk_absorption(delta: int) -> void:
	Alcohol.change_pending_drunk_absorption(self, delta)


func recover_alcohol(drunk_amount: int, pending_amount: int) -> void:
	change_pending_drunk_absorption(-maxi(0, pending_amount))
	if drunk_amount > 0:
		Alcohol.set_drunk_level(self, drunk_level - drunk_amount)


func recover_heat(amount: int, source: String = "recovery") -> Dictionary:
	var previous := suspicion_level()
	SecurityPressure.decrease_current_suspicion(self, maxi(0, amount), false)
	var applied := suspicion_level() - previous
	if applied != 0:
		heat_changed.emit(applied, suspicion_level(), source, {"environment_id": str(current_environment.get("id", ""))})
	return ScenarioSession.publish_heat_change(self, previous, applied, source)


func suppress_drunk_distortion(turns: int) -> void:
	drunk_distortion_suppression_turns = maxi(drunk_distortion_suppression_turns, maxi(0, turns))


func drunk_distortion_suppressed() -> bool:
	return drunk_distortion_suppression_turns > 0


func update_drunk_absorption(now_msec: int = -1) -> Dictionary:
	return Alcohol.update_drunk_absorption(self, now_msec)


func has_pending_drunk_absorption() -> bool:
	return pending_drunk_absorption_amount() > 0


func pending_drunk_absorption_amount() -> int:
	var total := 0
	for entry_value in pending_drunk_absorption:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		total += maxi(0, int((entry_value as Dictionary).get("remaining", 0)))
	return total


func consume_tutorial_drunk_coffee_intervention() -> Dictionary:
	var pending: Array = JsonCoerceScript._copy_array(narrative_flags.get(TUTORIAL_DRUNK_COFFEE_PENDING_FLAG, []))
	while not pending.is_empty():
		var entry_value: Variant = pending.pop_front()
		if pending.is_empty():
			narrative_flags.erase(TUTORIAL_DRUNK_COFFEE_PENDING_FLAG)
		else:
			narrative_flags[TUTORIAL_DRUNK_COFFEE_PENDING_FLAG] = pending
		if typeof(entry_value) == TYPE_DICTIONARY:
			return (entry_value as Dictionary).duplicate(true)
	narrative_flags.erase(TUTORIAL_DRUNK_COFFEE_PENDING_FLAG)
	return {}


func change_alcoholic(delta: int) -> void:
	if delta == 0:
		return
	alcoholic_level = clampi(alcoholic_level + delta, 0, ALCOHOL_MAX)


func change_baseline_luck(delta: int) -> void:
	if delta == 0:
		return
	_earned_baseline_luck = clampi(_earned_baseline_luck + delta, BASELINE_LUCK_MIN, BASELINE_LUCK_MAX)


func _carried_collection_baseline_luck() -> int:
	const CACHE_KEY := "carried_collection_baseline_luck"
	if _item_effect_total_cache.has(CACHE_KEY):
		return int(_item_effect_total_cache[CACHE_KEY])
	var total := 0
	var seen_instances := {}
	for entry in inventory:
		if not entry is Dictionary:
			continue
		var meta: Variant = entry.get("meta_collection")
		if not meta is Dictionary or meta.get("item_class") != CollectionItemResolver.ITEM_CLASS_COLLECTION:
			continue
		var instance_id := int(meta.get("instance_id", 0))
		if instance_id <= 0 or seen_instances.has(instance_id):
			continue
		seen_instances[instance_id] = true
		var effect: Variant = entry.get("effect")
		if effect is Dictionary:
			total += _numeric_effect_value(effect, "baseline_luck_delta")
	_item_effect_total_cache[CACHE_KEY] = total
	return total


func effective_luck() -> int:
	var gap := maxi(0, alcoholic_level - drunk_level)
	return clampi(
		baseline_luck + _drunk_luck_bonus() - _alcohol_dependency_penalty(gap) + _scratch_temporary_luck_bonus(),
		EFFECTIVE_LUCK_MIN,
		EFFECTIVE_LUCK_MAX
	)


func _scratch_temporary_luck_bonus() -> int:
	var bonus := int(narrative_flags.get("scratch_midnight_luck_bonus", 0))
	var expires_turn := int(narrative_flags.get("scratch_midnight_luck_expires_turn", 0))
	var current_turn := maxi(0, int(current_environment.get("turns", 0)))
	return bonus if bonus != 0 and current_turn < expires_turn else 0


func luck_win_chance_bonus() -> int:
	return effective_luck()


func drunk_time_scale() -> float:
	var normalized := clampf(float(drunk_level) / float(ALCOHOL_MAX), 0.0, 1.0)
	var scale := 1.0 - (1.0 - DRUNK_TIME_SCALE_MIN) * pow(normalized, DRUNK_TIME_SCALE_EXPONENT)
	return clampf(scale, DRUNK_TIME_SCALE_MIN, 1.0)


func drunk_time_scale_percent() -> int:
	return clampi(int(round(drunk_time_scale() * 100.0)), int(round(DRUNK_TIME_SCALE_MIN * 100.0)), 100)


func luck_payout_bonus(stake: int, won: bool = true) -> int:
	if not won or stake <= 0:
		return 0
	var luck := effective_luck()
	if luck == 0:
		return 0
	return int(round(float(stake) * float(luck) * 0.03))


func alcohol_adjusted_suspicion_delta(amount: int) -> int:
	if amount == 0:
		return 0
	if amount > 0:
		return maxi(1, int(ceil(float(amount) * alcohol_heat_multiplier())))
	if drunk_level >= 70:
		return -maxi(1, int(round(float(abs(amount)) * 0.80)))
	return amount


func alcohol_heat_multiplier() -> float:
	return Alcohol.alcohol_heat_multiplier(self)


func alcohol_condition_label() -> String:
	if drunk_level <= 0 and alcoholic_level > 0:
		return "dry"
	if drunk_level <= 10:
		return "sober"
	if drunk_level <= 25:
		return "warm"
	if drunk_level <= 45:
		return "buzzed"
	if drunk_level <= 70:
		return "drunk"
	return "sloppy"


func alcohol_pressure_summary() -> String:
	return Alcohol.alcohol_pressure_summary(self)


func security_risk_bonus(action_kind: String = "cheat") -> int:
	return SecurityPressure.security_risk_bonus(self, action_kind)


func security_action_pressure(action_kind: String, stake: int, projected_level: int = -1) -> Dictionary:
	return SecurityPressure.security_action_pressure(self, action_kind, stake, projected_level)


func blackjack_suspicion_delta_before_backoff(amount: int) -> int:
	if amount <= 0 or suspicion_level() >= BLACKJACK_BACKOFF_HEAT:
		return 0
	return mini(amount, BLACKJACK_BACKOFF_HEAT - suspicion_level())


func blackjack_tutorial_peek_reprieve_eligible(action_id: String, environment: Dictionary = {}) -> bool:
	if action_id != "peek_hole_card" or not is_tutorial_run():
		return false
	var source := current_environment if environment.is_empty() else environment
	if str(source.get("archetype_id", "")) != TIER_TWO_UNDERGROUND_SOURCE_ID:
		return false
	var game_states := JsonCoerceScript._copy_dict(source.get("game_states", {}))
	var table_value: Variant = game_states.get("blackjack", null)
	if typeof(table_value) != TYPE_DICTIONARY or (table_value as Dictionary).is_empty():
		return false
	return not bool((table_value as Dictionary).get("tutorial_count_completed", false))


func apply_blackjack_heat_backoff(result: Dictionary) -> Dictionary:
	return SecurityPressure.apply_blackjack_heat_backoff(self, result)


func grand_casino_heat_reroute_available() -> bool:
	return _grand_casino_run_facade.grand_casino_heat_reroute_available()


func handle_grand_casino_heat_reroute(trigger_context: String = "") -> bool:
	if run_status == RUN_STATUS_ENDED or run_status == RUN_STATUS_FAILED:
		return false
	if tutorial_main_floor_only():
		return false
	if not _is_grand_casino_environment(current_environment):
		return false
	if _crew_heist_whale_attention_active():
		return true
	var status := demo_objective_status()
	if not bool(status.get("grand_casino_objective", false)):
		return false
	if bool(status.get("showdown_pending", false)) or bool(status.get("showdown_active", false)):
		return true
	if not bool(status.get("heat_route_ready", false)) and not bool(status.get("dirty_money_showdown_ready", false)):
		return false
	CasinoRewards.evaluate_objective_state(self, status)
	if not trigger_context.strip_edges().is_empty():
		narrative_flags["grand_casino_heat_reroute_context"] = trigger_context
	var next_status := demo_objective_status()
	return bool(next_status.get("showdown_pending", false)) or bool(next_status.get("showdown_active", false))


func grand_casino_staff_attention_status(environment: Dictionary = {}, forced_heat_threshold: int = 95) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_staff_attention_status(environment, forced_heat_threshold)


func demo_objective_status(environment: Dictionary = {}) -> Dictionary:
	var source := environment if not environment.is_empty() else current_environment
	var value: Variant = source.get("demo_objective")
	if value is not Dictionary or value.is_empty():
		return {"active": false}
	var objective: Dictionary = value
	if _is_grand_casino_objective(objective):
		return _grand_casino_demo_objective_status(source, objective)
	var objective_type := str(objective.get("type", "")).strip_edges()
	var target_bankroll := maxi(0, int(objective.get("target_bankroll", 0)))
	var remaining := maxi(0, target_bankroll - bankroll)
	var complete := false
	match objective_type:
		"bankroll_target":
			complete = bankroll >= target_bankroll
		_:
			complete = false
	var title := str(objective.get("title", "Beat the house"))
	var summary := str(objective.get("summary", "Reach the objective."))
	var victory_message := str(objective.get("victory_message", "You beat the house for now."))
	var finale_event_id := str(objective.get("finale_event_id", "")).strip_edges()
	var finale_required := not finale_event_id.is_empty()
	var finale_pending := finale_required and bool(narrative_flags.get("demo_finale_pending", false)) and str(narrative_flags.get("demo_finale_event_id", "")) == finale_event_id
	return {
		"active": true,
		"id": str(objective.get("id", "")),
		"type": objective_type,
		"title": title,
		"summary": summary,
		"target_bankroll": target_bankroll,
		"current_bankroll": bankroll,
		"remaining_bankroll": remaining,
		"complete": complete,
		"victory_message": victory_message,
		"finale_required": finale_required,
		"finale_event_id": finale_event_id,
		"finale_pending": finale_pending,
	}


func evaluate_environment_objective_state() -> Dictionary:
	var status := demo_objective_status()
	if not bool(status.get("active", false)):
		return status
	if run_status == RUN_STATUS_ENDED or run_status == RUN_STATUS_FAILED:
		return status
	if _crew_heist_whale_attention_active():
		return status
	if bool(status.get("grand_casino_objective", false)):
		CasinoRewards.evaluate_objective_state(self, status)
		return demo_objective_status()
	if not bool(status.get("complete", false)):
		return status
	var objective := JsonCoerceScript._copy_dict(current_environment.get("demo_objective", {}))
	var finale_event_id := str(objective.get("finale_event_id", "")).strip_edges()
	if not finale_event_id.is_empty():
		var required_kind := str(objective.get("finale_requires_kind", "")).strip_edges()
		if not required_kind.is_empty() and str(current_environment.get("kind", "")) != required_kind:
			return status
		if bool(objective.get("finale_requires_watched", false)):
			var watch_status := pit_boss_watch_status(current_environment)
			if not bool(watch_status.get("active", false)) or not bool(watch_status.get("watched", false)):
				narrative_flags["demo_finale_ready"] = true
				narrative_flags["demo_finale_event_id"] = finale_event_id
				return demo_objective_status()
		_trigger_demo_finale(status, objective)
		return demo_objective_status()
	_complete_demo_objective(status)
	return demo_objective_status()


func record_grand_casino_game_result(result: Dictionary) -> void:
	CasinoRewards.record_game_result(self, result)


func record_profile_game_result(result: Dictionary) -> void:
	if result.is_empty() or not bool(result.get("ok", false)):
		return
	var game_id := str(result.get("game_id", "")).strip_edges()
	if game_id.is_empty():
		return
	var tallies := JsonCoerceScript._copy_dict(narrative_flags.get("profile_games_played", {}))
	if not result.get("continues_paid_attempt", false):
		tallies[game_id] = maxi(0, int(tallies.get(game_id, 0))) + 1
	narrative_flags["profile_games_played"] = tallies
	var deltas := JsonCoerceScript._copy_dict(result.get("deltas", {}))
	var bankroll_delta := int(deltas.get("bankroll_delta", result.get("bankroll_delta", 0)))
	if str(result.get("currency", "")) == "chips":
		bankroll_delta = int(deltas.get("chips_delta", result.get("chips_delta", 0)))
		var applied: Variant = result.get("applied_currency_settlement")
		var valid_applied := typeof(applied) == TYPE_DICTIONARY
		if valid_applied:
			valid_applied = str(applied.get("schema", "")) == "bth.applied_currency_settlement/v1" and str(applied.get("currency", "")) == "chips"
			for key in ["delta", "cash_delta", "chips_delta", "nominal_cash_delta", "nominal_chips_delta"]:
				var value: Variant = applied.get(key)
				if typeof(value) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(value)) or float(value) != float(int(value)):
					valid_applied = false
			if valid_applied:
				valid_applied = int(applied.cash_delta) == 0 and int(applied.nominal_cash_delta) == 0 \
						and int(applied.delta) == int(applied.chips_delta) \
						and int(applied.chips_delta) <= 0 and int(applied.chips_delta) >= int(applied.nominal_chips_delta)
		if valid_applied:
			bankroll_delta = int(applied.delta)
	if bankroll_delta > 0:
		narrative_flags["profile_bankroll_won"] = maxi(0, int(narrative_flags.get("profile_bankroll_won", 0))) + bankroll_delta
		narrative_flags["profile_biggest_single_win"] = maxi(maxi(0, int(narrative_flags.get("profile_biggest_single_win", 0))), bankroll_delta)
	elif bankroll_delta < 0:
		narrative_flags["profile_bankroll_lost"] = maxi(0, int(narrative_flags.get("profile_bankroll_lost", 0))) + absi(bankroll_delta)
	CasinoRewards.try_spawn_invitation_from_table_win(self, game_id, bankroll_delta, result)


func record_background_game_result(result: Dictionary) -> void:
	if result.is_empty() or not bool(result.get("ok", false)):
		return
	var game_id := str(result.get("game_id", result.get("source_id", ""))).strip_edges()
	if game_id.is_empty():
		return
	var all_stats := JsonCoerceScript._copy_dict(narrative_flags.get("background_game_runtime_stats", {}))
	var stats := JsonCoerceScript._copy_dict(all_stats.get(game_id, {}))
	if stats.is_empty() and game_id == "slot":
		stats = JsonCoerceScript._copy_dict(narrative_flags.get("offscreen_slot_autoplay_stats", {}))
	stats["actions"] = maxi(0, int(stats.get("actions", stats.get("spins", 0)))) + 1
	stats["net"] = int(stats.get("net", 0)) + int(result.get("cash_equivalent_delta", result.get("bankroll_delta", result.get("chips_delta", 0))))
	stats["wins"] = maxi(0, int(stats.get("wins", 0))) + (1 if bool(result.get("won", false)) else 0)
	stats.erase("spins")
	all_stats[game_id] = stats
	narrative_flags["background_game_runtime_stats"] = all_stats
	narrative_flags.erase("offscreen_slot_autoplay_stats")
	record_profile_game_result(result)
	if str(result.get("environment_archetype_id", "")) == GRAND_CASINO_ARCHETYPE_ID:
		record_grand_casino_game_result(result)


func reconcile_grand_casino_invitation_uniqueness() -> void:
	CasinoRewards.reconcile_invitation_uniqueness(self)


func _sync_grand_casino_showdown_event(environment: Dictionary) -> bool:
	if not _is_grand_casino_environment(environment) or is_terminal() or tutorial_main_floor_only():
		return false
	if not bool(narrative_flags.get("the_house_calls_pending", false)):
		return false
	if str(narrative_flags.get("grand_casino_showdown_step", "")) == GRAND_CASINO_SHOWDOWN_STEP_DUEL:
		return false
	return CasinoRewards.set_environment_event_presence(environment, GRAND_CASINO_SHOWDOWN_EVENT_ID, true, false)


func _grand_casino_demo_objective_status(source: Dictionary, objective: Dictionary) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_demo_objective_status(source, objective)


func _grant_grand_casino_players_card_tier(target_tier: String, queue_dialogue: bool) -> bool:
	return CasinoRewards.grant_players_card_tier(self, target_tier, queue_dialogue)


func prepare_grand_casino_gold_review_start() -> Dictionary:
	return CasinoRewards.prepare_gold_review_start(self)


func claim_grand_casino_players_card_tier() -> Dictionary:
	return CasinoRewards.claim_players_card_tier(self)


func complete_grand_casino_high_roller_cashout(config: Dictionary = {}) -> Dictionary:
	return CasinoRewards.complete_high_roller_cashout(self, config)


func _trigger_grand_casino_showdown(status: Dictionary, trigger_reason: String) -> void:
	CasinoShowdown.trigger(self, status, trigger_reason)


func grand_casino_showdown_status(config: Dictionary = {}, _preview_choice_id: String = "") -> Dictionary:
	return _grand_casino_run_facade.grand_casino_showdown_status(config, _preview_choice_id)


func grand_casino_showdown_walk_status() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_showdown_walk_status()


func grand_casino_showdown_interrogation_status(config: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_showdown_interrogation_status(config)


func grand_casino_showdown_interrogation_choices(config: Dictionary = {}) -> Array:
	return _grand_casino_run_facade.grand_casino_showdown_interrogation_choices(config)


func start_grand_casino_showdown(config: Dictionary = {}) -> Dictionary:
	return CasinoShowdown.start(self, config)


func grand_casino_showdown_walk_item_index(item_id: String) -> int:
	if is_portable_ticket_pile_item(item_id) and int(portable_ticket_pile_summary(item_id).get("ticket_count", 0)) > 0:
		return -1
	return available_carried_item_index(item_id)


func resolve_grand_casino_showdown_walk(method: String, item_id: String, config: Dictionary = {}) -> Dictionary:
	return CasinoShowdown.resolve_walk(self, method, item_id, config)


func continue_grand_casino_showdown_pat_down(config: Dictionary = {}) -> Dictionary:
	if not bool(narrative_flags.get("grand_casino_showdown_active", false)) or str(narrative_flags.get("grand_casino_showdown_step", "")) != GRAND_CASINO_SHOWDOWN_STEP_PAT_DOWN:
		return {"ok": false, "message": "The search is not waiting."}
	CasinoShowdown.prepare_interrogation(self, config)
	var status := grand_casino_showdown_interrogation_status(config)
	return {
		"ok": true,
		"message": str(status.get("evidence_text", "Rourke opens the run ledger.")),
		"status": grand_casino_showdown_status(config),
	}


func resolve_grand_casino_showdown_interrogation(choice_id: String, config: Dictionary = {}) -> Dictionary:
	return CasinoShowdown.resolve_interrogation(self, choice_id, config)


func _begin_grand_casino_duel(terms: Dictionary) -> Dictionary:
	return CasinoShowdown.begin_duel(self, terms)


func grand_casino_outward_travel_locked() -> bool:
	return _grand_casino_run_facade.grand_casino_outward_travel_locked()


func grand_casino_duel_active(environment: Dictionary = {}) -> bool:
	return _grand_casino_run_facade.grand_casino_duel_active(environment)


func grand_casino_duel_status() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_status()


func grand_casino_duel_terms() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_terms()


func grand_casino_duel_session() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_session()


func grand_casino_duel_session_readonly() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_session_readonly()


func persist_grand_casino_duel_session(session: Dictionary) -> void:
	var state := grand_casino_duel_status()
	if str(state.get("status", "")) != "active":
		return
	var saved := session.duplicate(true)
	for key in ["surface_time_msec", "drunk_scaled_surface_time_msec", "boss_table_detail"]:
		saved.erase(key)
	state["blackjack_session"] = saved
	narrative_flags["grand_casino_duel_state"] = state


func grand_casino_duel_action_time_msec() -> int:
	return _grand_casino_run_facade.grand_casino_duel_action_time_msec()


func grand_casino_duel_current_edge() -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_current_edge()


func grand_casino_duel_call_out(edge_id: String) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_duel_call_out(edge_id)


func apply_grand_casino_duel_hand(hand_result: Dictionary) -> Dictionary:
	return CasinoShowdown.apply_duel_hand(self, hand_result)


func _finalize_grand_casino_duel_if_complete(state: Dictionary) -> void:
	CasinoShowdown.finalize_duel_if_complete(self, state)


func _grand_casino_showdown_fact_snapshot() -> Dictionary:
	return _grand_casino_run_facade._grand_casino_showdown_fact_snapshot()


func _showdown_evidence_definition(definitions: Array, evidence_id: String) -> Dictionary:
	for definition_value in definitions:
		if typeof(definition_value) == TYPE_DICTIONARY and str((definition_value as Dictionary).get("id", "")) == evidence_id:
			return (definition_value as Dictionary).duplicate(true)
	return {}


func _signed_showdown_value(value: int) -> String:
	return "+%d" % value if value > 0 else str(value)


func apply_demo_finale_result(finale_data: Dictionary) -> Dictionary:
	return CasinoShowdown.apply_demo_finale_result(self, finale_data)


func _clear_grand_casino_clean_cashout_ready() -> void:
	narrative_flags["grand_casino_high_roller_ready"] = false
	narrative_flags["high_roller_cashout_pending"] = false
	narrative_flags["%s_pending" % GRAND_CASINO_HIGH_ROLLER_EVENT_ID] = false
	if not bool(narrative_flags.get("grand_casino_showdown_pending", false)) and not bool(narrative_flags.get("grand_casino_showdown_active", false)):
		if run_status == RUN_STATUS_ACTIVE or run_status == RUN_STATUS_DISTRESSED:
			narrative_flags["grand_casino_endgame_state"] = GRAND_CASINO_STATE_PRE


func _grand_casino_showdown_modifier_breakdown(choice_id: String) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_showdown_modifier_breakdown(choice_id)


func _grand_casino_showdown_item_modifier(has_cheat_evidence: bool) -> int:
	return _grand_casino_run_facade._grand_casino_showdown_item_modifier(has_cheat_evidence)


func _grand_casino_showdown_alcohol_debt_penalty() -> int:
	return _grand_casino_run_facade._grand_casino_showdown_alcohol_debt_penalty()


func _grand_casino_showdown_prior_boss_modifier() -> int:
	return _grand_casino_run_facade._grand_casino_showdown_prior_boss_modifier()


func _complete_demo_objective(status: Dictionary, override_message: String = "", finale_context: Dictionary = {}) -> void:
	var message := str(status.get("victory_message", "You beat the house for now."))
	if not override_message.strip_edges().is_empty():
		message = override_message.strip_edges()
	narrative_flags["demo_victory"] = true
	narrative_flags["demo_objective_id"] = str(status.get("id", ""))
	narrative_flags["demo_victory_message"] = message
	if not finale_context.is_empty():
		for key in finale_context.keys():
			narrative_flags[str(key)] = finale_context[key]
		narrative_flags["demo_finale_completed"] = true
	run_status = RUN_STATUS_ENDED
	run_failure_reason = FAILURE_NONE
	run_failure_message = ""
	retire_pending_talk_events()
	if not _story_log_has_demo_victory(str(status.get("id", ""))):
		var story_entry := {
			"type": "demo_victory",
			"objective_id": str(status.get("id", "")),
			"environment_id": str(current_environment.get("id", "")),
			"environment_archetype_id": str(current_environment.get("archetype_id", "")),
			"bankroll": bankroll,
			"target_bankroll": int(status.get("target_bankroll", 0)),
			"message": message,
			"ended": true,
		}
		for key in finale_context.keys():
			story_entry[str(key)] = finale_context[key]
		log_story(story_entry)


func _trigger_demo_finale(status: Dictionary, objective: Dictionary) -> void:
	var event_id := str(objective.get("finale_event_id", "")).strip_edges()
	if event_id.is_empty():
		return
	_ensure_current_event_id(event_id)
	narrative_flags["demo_finale_ready"] = true
	narrative_flags["demo_finale_pending"] = true
	narrative_flags["demo_finale_event_id"] = event_id
	narrative_flags["demo_objective_id"] = str(status.get("id", ""))
	narrative_flags["demo_finale_target_bankroll"] = int(status.get("target_bankroll", 0))
	narrative_flags["%s_pending" % event_id] = true
	if not _story_log_has_type("demo_finale_triggered", event_id):
		log_story({
			"type": "demo_finale_triggered",
			"event_id": event_id,
			"objective_id": str(status.get("id", "")),
			"environment_id": str(current_environment.get("id", "")),
			"environment_archetype_id": str(current_environment.get("archetype_id", "")),
			"bankroll": bankroll,
			"target_bankroll": int(status.get("target_bankroll", 0)),
			"message": str(objective.get("finale_trigger_message", "The House Calls.")),
		})


func _ensure_current_event_id(event_id: String) -> void:
	if current_environment.is_empty() or event_id.is_empty():
		return
	var event_ids := JsonCoerceScript._copy_array(current_environment.get("event_ids", []))
	if not event_ids.has(event_id):
		event_ids.append(event_id)
	current_environment["event_ids"] = event_ids
	current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(current_environment)


func _clear_demo_finale_pending(event_id: String) -> void:
	narrative_flags["demo_finale_pending"] = false
	if not event_id.is_empty():
		narrative_flags["%s_pending" % event_id] = false


func _log_demo_finale_result(event_id: String, branch: String, message: String, terminal: bool) -> void:
	log_story({
		"type": "demo_finale_result",
		"event_id": event_id,
		"branch": branch,
		"environment_id": str(current_environment.get("id", "")),
		"environment_archetype_id": str(current_environment.get("archetype_id", "")),
		"bankroll": bankroll,
		"suspicion_delta": 0,
		"message": message,
		"ended": terminal,
	})


func pit_boss_watch_status(environment: Dictionary = {}) -> Dictionary:
	return CasinoFloor.pit_boss_watch_status(self, environment)


func record_grand_casino_room_heat_gain(room_id: String, amount: int) -> void:
	var normalized_room := room_id.strip_edges()
	if not GRAND_CASINO_ARCHETYPE_IDS.has(normalized_room) or amount <= 0:
		return
	grand_casino_room_heat_accumulators = CasinoFloor.normalize_room_heat_accumulators(grand_casino_room_heat_accumulators)
	grand_casino_room_heat_accumulators[normalized_room] = maxi(0, int(grand_casino_room_heat_accumulators.get(normalized_room, 0)) + amount)


func grand_casino_living_floor_snapshot(environment: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_living_floor_snapshot(environment)


func _sync_grand_casino_runtime_object_manifest_entries(environment: Dictionary) -> bool:
	return CasinoFloor.sync_runtime_object_manifest_entries(self, environment)


func grand_casino_staffing_snapshot(environment: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_staffing_snapshot(environment)


func grand_casino_staff_member_for_game(game_id: String, environment: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_staff_member_for_game(game_id, environment)


func grand_casino_staff_member_for_game_preview(game_id: String, environment: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade.grand_casino_staff_member_for_game_preview(game_id, environment)


func grand_casino_staff_profile_rng(role_id: String, assignment_id: String, day_index: int) -> RngStream:
	return _grand_casino_run_facade.grand_casino_staff_profile_rng(role_id, assignment_id, day_index)


func pending_grand_casino_entry_cue() -> Dictionary:
	var cue: Variant = grand_casino_staffing.get("entry_cue", {})
	return (cue as Dictionary).duplicate(true) if typeof(cue) == TYPE_DICTIONARY else {}


func consume_grand_casino_entry_cue() -> Dictionary:
	var cue := pending_grand_casino_entry_cue()
	if cue.is_empty():
		return {}
	grand_casino_staffing["entry_cue"] = {}
	if bool(cue.get("rotation", false)):
		grand_casino_staffing["rotation_cue_shown_day"] = maxi(1, int(cue.get("day", game_day())))
	return cue


func _initialize_grand_casino_staffing(environment: Dictionary = {}) -> void:
	var source := current_environment if environment.is_empty() else environment
	if not _is_grand_casino_environment(source):
		return
	var current_day := game_day()
	if int(grand_casino_staffing.get("day", 0)) == current_day and not _grand_casino_staff_assignments(grand_casino_staffing).is_empty():
		return
	var prior_cue: Dictionary = grand_casino_staffing.get("entry_cue", {}) if typeof(grand_casino_staffing.get("entry_cue", {})) == TYPE_DICTIONARY else {}
	var shown_day := maxi(0, int(grand_casino_staffing.get("rotation_cue_shown_day", 0)))
	grand_casino_staffing = _grand_casino_staffing_for_day(current_day, _grand_casino_staff_config(source))
	grand_casino_staffing["entry_cue"] = prior_cue
	grand_casino_staffing["rotation_cue_shown_day"] = shown_day


func _grand_casino_staffing_projection(environment: Dictionary) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_staffing_projection(environment)


func _grand_casino_staffing_for_day(day_index: int, config_override: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_staffing_for_day(day_index, config_override)


func _grand_casino_staffing_for_previous_day(day_index: int, config: Dictionary, chance: int) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_staffing_for_previous_day(day_index, config, chance)


func _grand_casino_staff_pick(roster: Array, previous: Dictionary, rng: RngStream, rotate: bool) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_staff_pick(roster, previous, rng, rotate)


func _grand_casino_staff_config(environment: Dictionary = {}) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_staff_config(environment)


func _grand_casino_staff_roster(config: Dictionary, role_id: String) -> Array:
	return _grand_casino_run_facade._grand_casino_staff_roster(config, role_id)


func _grand_casino_has_prior_visit() -> bool:
	return _grand_casino_run_facade._grand_casino_has_prior_visit()


func _grand_casino_dominant_memory_key(config: Dictionary) -> String:
	return _grand_casino_run_facade._grand_casino_dominant_memory_key(config)


func _create_seeded_run_rng(stream_key: String) -> RngStream:
	var rng := RngStream.new()
	rng.configure(seed_value, seed_value)
	return rng.fork(stream_key)


static func _grand_casino_staff_assignments(staffing: Dictionary) -> Dictionary:
	return GrandCasinoRunFacadeScript._grand_casino_staff_assignments(staffing)


func linda_cage_snapshot() -> Dictionary:
	if linda_cage_state.is_empty():
		linda_cage_state = CasinoFloor.default_linda_cage_state()
	return linda_cage_state.duplicate(true)


func _grand_casino_room_id_from_context(context: Dictionary) -> String:
	return _grand_casino_run_facade._grand_casino_room_id_from_context(context)


func _grand_casino_room_id_for_environment(environment: Dictionary) -> String:
	return _grand_casino_run_facade._grand_casino_room_id_for_environment(environment)


func _grand_casino_room_display_name(room_id: String) -> String:
	return _grand_casino_run_facade._grand_casino_room_display_name(room_id)


func sync_grand_casino_entry_bankroll_after_travel_result(result: Dictionary) -> void:
	CasinoRewards.sync_entry_bankroll_after_travel_result(self, result)


func _is_grand_casino_objective(objective: Dictionary) -> bool:
	return str(objective.get("id", "")).strip_edges() == GRAND_CASINO_OBJECTIVE_ID


func is_grand_casino_environment(environment: Dictionary = {}) -> bool:
	var source := current_environment if environment.is_empty() else environment
	return _is_grand_casino_environment(source)


func _is_grand_casino_environment(environment: Dictionary) -> bool:
	if environment.is_empty():
		return false
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	if GRAND_CASINO_ARCHETYPE_IDS.has(archetype_id):
		return true
	var environment_id := str(environment.get("id", "")).strip_edges()
	if GRAND_CASINO_ARCHETYPE_IDS.has(environment_id):
		return true
	return GRAND_CASINO_ARCHETYPE_IDS.has(SecurityPressure.location_id_from_generated_environment_id(environment_id))


func _grand_casino_active_security_event_sources(environment: Dictionary) -> Array:
	return _grand_casino_run_facade._grand_casino_active_security_event_sources(environment)


func _grand_casino_objective_config(objective: Dictionary) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_objective_config(objective)


func _grand_casino_players_card_awarded_tier() -> String:
	return _grand_casino_run_facade._grand_casino_players_card_awarded_tier()


func _grand_casino_players_card_tier_index(tier_id: String) -> int:
	return _grand_casino_run_facade._grand_casino_players_card_tier_index(tier_id)


func _grand_casino_players_card_tier_definitions(config: Dictionary) -> Array:
	return _grand_casino_run_facade._grand_casino_players_card_tier_definitions(config)


func _grand_casino_players_card_tier_definition(config: Dictionary, tier_id: String) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_players_card_tier_definition(config, tier_id)


func _grand_casino_players_card_next_definition(config: Dictionary, tier_id: String) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_players_card_next_definition(config, tier_id)


func _grand_casino_players_card_benefits(config: Dictionary, tier_id: String) -> Array:
	return _grand_casino_run_facade._grand_casino_players_card_benefits(config, tier_id)


func _grand_casino_derived_state(source: Dictionary, high_roller_ready: bool, showdown_pending: bool, showdown_active: bool) -> String:
	return _grand_casino_run_facade._grand_casino_derived_state(source, high_roller_ready, showdown_pending, showdown_active)


func _grand_casino_objective_summary(high_roller_ready: bool, showdown_pending: bool, heat_route_ready: bool, dirty_money_showdown_ready: bool, money_target_met: bool, game_target_met: bool, _target_bankroll: int, required_net: int, remaining_games: int) -> String:
	return _grand_casino_run_facade._grand_casino_objective_summary(high_roller_ready, showdown_pending, heat_route_ready, dirty_money_showdown_ready, money_target_met, game_target_met, _target_bankroll, required_net, remaining_games)


func _grand_casino_result_has_wager(result: Dictionary) -> bool:
	return _grand_casino_run_facade._grand_casino_result_has_wager(result)


func _grand_casino_result_pit_boss_heat_bonus(result: Dictionary) -> int:
	return _grand_casino_run_facade._grand_casino_result_pit_boss_heat_bonus(result)


func _append_unique_string(values: Array, id: String) -> void:
	if id.is_empty():
		return
	if not values.has(id):
		values.append(id)


func current_demo_victory_message() -> String:
	var message := str(narrative_flags.get("demo_victory_message", ""))
	if not message.strip_edges().is_empty():
		return message
	return str(demo_objective_status().get("victory_message", "You beat the house for now."))


static func portable_ticket_origin_key(environment: Dictionary) -> String:
	var world_node_id := str(environment.get("world_node_id", "")).strip_edges()
	if not world_node_id.is_empty():
		return "world:%s" % world_node_id
	var environment_id := str(environment.get("id", "")).strip_edges()
	if not environment_id.is_empty():
		return "environment:%s" % environment_id
	var archetype_id := str(environment.get("archetype_id", "")).strip_edges()
	return "archetype:%s" % archetype_id if not archetype_id.is_empty() else ""


static func portable_ticket_origin_name(environment: Dictionary) -> String:
	var fallback := str(environment.get("archetype_id", environment.get("id", "location"))).replace("_", " ").capitalize()
	return str(environment.get("display_name", fallback)).strip_edges()


static func portable_ticket_kind_for_item(item_id: String) -> String:
	var clean_id := item_id.strip_edges()
	for kind_value in PORTABLE_TICKET_ITEM_IDS.keys():
		var kind := str(kind_value)
		if str(PORTABLE_TICKET_ITEM_IDS.get(kind, "")) == clean_id:
			return kind
	return ""


static func is_portable_ticket_pile_item(item_id: String) -> bool:
	return not portable_ticket_kind_for_item(item_id).is_empty()


func portable_ticket_state(kind: String, environment: Dictionary) -> Dictionary:
	var clean_kind := kind.strip_edges()
	var origin_key := portable_ticket_origin_key(environment)
	if not PORTABLE_TICKET_KINDS.has(clean_kind) or origin_key.is_empty():
		return {}
	var origins_value: Variant = portable_ticket_piles.get(clean_kind, {})
	if typeof(origins_value) != TYPE_DICTIONARY:
		return {}
	var state_value: Variant = (origins_value as Dictionary).get(origin_key, {})
	return state_value as Dictionary if typeof(state_value) == TYPE_DICTIONARY else {}


func remember_portable_ticket_state(kind: String, environment: Dictionary, state: Dictionary) -> void:
	TicketPiles.remember_state(self, kind, environment, state)


func capture_portable_ticket_piles_from_environment(environment: Dictionary, only_missing: bool = false) -> void:
	TicketPiles.capture_piles_from_environment(self, environment, only_missing)


func restore_portable_ticket_piles_to_environment(environment: Dictionary) -> void:
	TicketPiles.restore_piles_to_environment(self, environment)


func portable_ticket_pile_summary(item_id: String) -> Dictionary:
	return TicketPiles.pile_summary(self, item_id)


func surrender_portable_ticket_winners_to_sal(item_id: String) -> Dictionary:
	return TicketPiles.surrender_winners_to_sal(self, item_id)


func scene_item_acquisition_luck(item_id: String) -> int:
	if carries_item(item_id):
		return 0
	var definition := _item_definition(item_id)
	if str(definition.get("class", "")) != "souvenir":
		return 0
	var effect := JsonCoerceScript._copy_dict(definition.get("effect", {}))
	return int(effect.get("baseline_luck_delta", 0))


func add_item(item_id: String) -> void:
	if item_id.is_empty():
		return
	if not inventory.has(item_id):
		inventory.append(item_id)
		invalidate_inventory_effect_cache()


func remove_item(item_id: String) -> void:
	if item_id.is_empty():
		return
	if is_portable_ticket_pile_item(item_id) and int(portable_ticket_pile_summary(item_id).get("ticket_count", 0)) > 0:
		return
	inventory.erase(item_id)
	invalidate_inventory_effect_cache()
	if active_item_id == item_id:
		active_item_id = ""


func _migrate_first_night_crystal_ball() -> void:
	if not is_tutorial_run():
		return
	var modifiers: Dictionary = challenge_config.get("modifiers", {})
	var overrides: Dictionary = modifiers.get("tutorial_environment_overrides", {})
	var profile: Dictionary = overrides.get("apartment", {}).get("home_profile", {})
	if profile.get("starting_item_pool", []) != ["xray_glasses"]:
		return
	profile["starting_item_pool"] = ["crystal_ball"]
	modifiers["tutorial_pull_tab_reveal_item"] = "crystal_ball"
	var completed := JsonCoerceScript._copy_dict(narrative_flags.get("tutorial_lessons_completed", {}))
	if carries_item("xray_glasses") or bool(completed.get("tutorial_apartment_xray", false)):
		remove_item("xray_glasses")
		add_item("crystal_ball")
	if bool(completed.get("tutorial_open_map_corner", false)):
		completed["tutorial_crystal_ball_intro"] = true
		narrative_flags["tutorial_lessons_completed"] = completed
	if str(current_environment.get("archetype_id", "")) != "apartment":
		return
	for offer: Dictionary in current_environment.get("item_offers", []):
		if str(offer.get("id", "")) == "xray_glasses" and str(offer.get("source", "")) == "home_start":
			offer["id"] = "crystal_ball"
			offer["display_name"] = "Crystal Ball"
			current_environment.erase("object_manifest")
			current_environment.erase("object_manifest_digest")
			current_environment.erase("object_manifest_revision")
			break


func tutorial_pull_tab_reveal_item() -> String:
	if not is_tutorial_run():
		return ""
	return str(challenge_modifiers().get("tutorial_pull_tab_reveal_item", ""))


func carries_item(item_id: String) -> bool:
	if item_id.is_empty():
		return false
	for entry in inventory:
		if _inventory_item_id(entry) == item_id:
			return true
	return false


func available_carried_item_index(item_id: String) -> int:
	if item_id.is_empty():
		return -1
	for index in range(inventory.size()):
		var entry: Variant = inventory[index]
		if _inventory_item_id(entry) != item_id:
			continue
		if typeof(entry) == TYPE_DICTIONARY:
			if bool(entry.get("reserved", false)) or bool(entry.get("locked", false)) \
					or bool(entry.get("collateral", false)) or not str(entry.get("reservation_id", "")).is_empty() \
					or not str(entry.get("reserved_for", "")).is_empty():
				continue
		return index
	return -1


func remove_available_carried_item(item_id: String) -> bool:
	var index := available_carried_item_index(item_id)
	if index < 0:
		return false
	if typeof(inventory[index]) == TYPE_STRING:
		remove_item(item_id)
	else:
		inventory.remove_at(index)
		invalidate_inventory_effect_cache()
		if active_item_id == item_id and available_carried_item_index(item_id) < 0:
			active_item_id = ""
	return true


func set_active_item(item_id: String) -> void:
	var next_active_item_id := item_id if inventory.has(item_id) else ""
	if active_item_id != next_active_item_id:
		active_item_id = next_active_item_id
		_inventory_presentation_revision += 1


func inventory_presentation_revision() -> int:
	return _inventory_presentation_revision


func item_effect_total(key: String, game_family: String = "", action_kind: String = "") -> int:
	var effect_key := key.strip_edges()
	if effect_key.is_empty():
		return 0
	var family_key := game_family.strip_edges()
	var action_key := action_kind.strip_edges()
	var cache_key := "%s|%s|%s" % [effect_key, family_key, action_key]
	if _item_effect_total_cache.has(cache_key):
		return int(_item_effect_total_cache.get(cache_key, 0))
	var effects_by_id := _item_effect_index()
	var owned_lookup := _owned_item_lookup()
	var total := 0
	for inventory_entry in inventory:
		var item_id := _inventory_item_id(inventory_entry)
		if item_id.is_empty():
			continue
		var effect := _inventory_entry_effect(inventory_entry)
		if effect.is_empty():
			effect = JsonCoerceScript._copy_dict(effects_by_id.get(item_id, {}))
		if effect.is_empty():
			continue
		total += _numeric_effect_value(effect, effect_key)
		if action_key == "cheat":
			total += _numeric_effect_value(effect, "cheat_%s" % effect_key)
		elif action_key == "legal":
			total += _numeric_effect_value(effect, "legal_%s" % effect_key)
		if not family_key.is_empty():
			var families := JsonCoerceScript._copy_dict(effect.get("families", {}))
			total += _numeric_effect_value(JsonCoerceScript._copy_dict(families.get(family_key, {})), effect_key)
		total += _synergy_effect_total(effect, effect_key, family_key, action_key, owned_lookup)
	_item_effect_total_cache[cache_key] = total
	return total


func item_effect_totals(keys: Array, game_family: String = "", action_kind: String = "") -> Dictionary:
	var normalized_keys: Array[String] = []
	for key_value in keys:
		var effect_key := str(key_value).strip_edges()
		if not effect_key.is_empty() and not normalized_keys.has(effect_key):
			normalized_keys.append(effect_key)
	normalized_keys.sort()
	if normalized_keys.is_empty():
		return {}
	var family_key := game_family.strip_edges()
	var action_key := action_kind.strip_edges()
	var cache_key := "%s|%s|%s" % [family_key, action_key, ",".join(normalized_keys)]
	if _item_effect_bundle_cache.has(cache_key):
		return (_item_effect_bundle_cache.get(cache_key, {}) as Dictionary).duplicate(false)
	var totals: Dictionary = {}
	for effect_key in normalized_keys:
		totals[effect_key] = item_effect_total(effect_key, family_key, action_key)
	_item_effect_bundle_cache[cache_key] = totals
	return totals.duplicate(false)


func _inventory_entry_effect(entry: Variant) -> Dictionary:
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = entry
	return JsonCoerceScript._copy_dict(data.get("effect", {}))


func _owned_item_lookup() -> Dictionary:
	if _owned_item_lookup_cache_valid:
		return _owned_item_lookup_cache
	var result := {}
	for inventory_entry in inventory:
		var item_id := _inventory_item_id(inventory_entry)
		if not item_id.is_empty():
			result[item_id] = true
	_owned_item_lookup_cache = result
	_owned_item_lookup_cache_valid = true
	return _owned_item_lookup_cache


func invalidate_inventory_effect_cache() -> void:
	_item_effect_total_cache.clear()
	_item_effect_bundle_cache.clear()
	_owned_item_lookup_cache.clear()
	_owned_item_lookup_cache_valid = false
	_inventory_presentation_revision += 1


func _synergy_effect_total(effect: Dictionary, effect_key: String, family_key: String, action_key: String, owned_lookup: Dictionary) -> int:
	var total := 0
	for synergy_value in JsonCoerceScript._copy_array(effect.get("synergies", [])):
		if typeof(synergy_value) != TYPE_DICTIONARY:
			continue
		var synergy: Dictionary = synergy_value
		if not _synergy_requirements_met(synergy, owned_lookup):
			continue
		var synergy_effects := JsonCoerceScript._copy_dict(synergy.get("effects", {}))
		total += _numeric_effect_value(synergy_effects, effect_key)
		if action_key == "cheat":
			total += _numeric_effect_value(synergy_effects, "cheat_%s" % effect_key)
		elif action_key == "legal":
			total += _numeric_effect_value(synergy_effects, "legal_%s" % effect_key)
		if not family_key.is_empty():
			var families := JsonCoerceScript._copy_dict(synergy.get("families", {}))
			var family_effect := JsonCoerceScript._copy_dict(families.get(family_key, {}))
			total += _numeric_effect_value(family_effect, effect_key)
	return total


static func _synergy_requirements_met(synergy: Dictionary, owned_lookup: Dictionary) -> bool:
	for item_id in JsonCoerceScript._string_array(JsonCoerceScript._copy_array(synergy.get("requires_all", []))):
		if not owned_lookup.has(str(item_id)):
			return false
	var required_any := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(synergy.get("requires_any", [])))
	if required_any.is_empty():
		return true
	for item_id in required_any:
		if owned_lookup.has(str(item_id)):
			return true
	return false


func remove_item_offer(item_id: String) -> void:
	var offers: Array = current_environment.get("item_offers", [])
	var removed_forfeited := false
	for index in range(offers.size() - 1, -1, -1):
		var offer: Variant = offers[index]
		if typeof(offer) == TYPE_DICTIONARY and offer.get("id", "") == item_id:
			removed_forfeited = removed_forfeited or bool((offer as Dictionary).get("forfeited_pawn_shelf", false))
			offers.remove_at(index)
	current_environment["item_offers"] = offers
	if removed_forfeited:
		remove_sals_forfeited_item(item_id)
	reconcile_environment_object_membership(current_environment)


func add_debt(debt_data: Dictionary) -> void:
	var normalized := SaveNormalization.normalize_debt_entries([debt_data])
	if normalized.is_empty():
		return
	var debt_entry: Dictionary = normalized[0]
	DebtLedger.apply_debt_item_modifiers_to_new_debt(self, debt_entry)
	if DebtLedger.merge_stackable_debt(self, debt_entry):
		_refresh_economy()
		return
	debt.append(debt_entry)
	_refresh_economy()


func repay_debt(debt_id: String, amount: int = -1) -> Dictionary:
	return DebtLedger.repay_debt(self, debt_id, amount)


func discounted_debt_settlement_preview(discount_percent: int) -> Dictionary:
	return DebtLedger.discounted_debt_settlement_preview(self, discount_percent)


func apply_discounted_debt_settlement(preview: Dictionary) -> Dictionary:
	return DebtLedger.apply_discounted_debt_settlement(self, preview)


func crew_reputation() -> int:
	if narrative_flags.has("crew_reputation"): return clampi(int(narrative_flags["crew_reputation"]), 0, CREW_REPUTATION_MAX)
	var highest := 0
	for member_id in CrewStateModelScript.MEMBER_IDS: highest = maxi(highest, crew_trust(member_id))
	return mini(highest, CREW_REPUTATION_MAX)


func crew_change_reputation(amount: int) -> int:
	narrative_flags["crew_reputation"] = clampi(crew_reputation() + amount, 0, CREW_REPUTATION_MAX)
	return int(narrative_flags["crew_reputation"])


func crew_reward_contact(member_id: String, interaction: String) -> bool:
	if not crew_member_present(member_id) or interaction not in ["crew_switch_reveal", "crew_knuckles_stash", "crew_knuckles_retrieve"]: return false
	var key := "crew_contact_reputation:%s:%s" % [member_id, interaction]
	if bool(narrative_flags.get(key, false)): return false
	narrative_flags[key] = true
	crew_add_trust(member_id, maxi(0, int(CrewPokerModelScript.config().get("session_trust", 2))), "meaningful_contact")
	return true


func crew_trust(member_id: String) -> int:
	return _crew_run_facade.crew_trust(member_id)


func crew_rank(member_id: String) -> String:
	return _crew_run_facade.crew_rank(member_id)


func crew_add_trust(member_id: String, amount: int, _reason: String = "", reputation_reward: int = -1) -> int:
	return _crew_run_facade.crew_add_trust(member_id, amount, _reason, reputation_reward)


func crew_recruit_member(member_id: String, host_capability: RefCounted = null) -> Dictionary:
	return _crew_run_facade.crew_recruit_member(member_id, host_capability)


func crew_meet_member(member_id: String, host_capability: RefCounted = null) -> Dictionary:
	return _crew_run_facade.crew_meet_member(member_id, host_capability)


func crew_record_recruitment_event_result(result: Dictionary) -> Dictionary:
	return _crew_run_facade.crew_record_recruitment_event_result(result)


func crew_recruitment_public_state(member_id: String) -> Dictionary:
	return _crew_run_facade.crew_recruitment_public_state(member_id)


func crew_rank_perks(member_id: String) -> Array:
	return _crew_run_facade.crew_rank_perks(member_id)


func crew_member_job_available(member_id: String) -> bool:
	return _crew_run_facade.crew_member_job_available(member_id)


func crew_present_member_ids(environment: Dictionary = {}) -> Array:
	return _crew_run_facade.crew_present_member_ids(environment)


func crew_member_present(member_id: String, environment: Dictionary = {}) -> bool:
	return _crew_run_facade.crew_member_present(member_id, environment)


func grant_shared_training_progress(progress_flag: String, trained_flag: String, required: int, amount: int = 1, apply_now: bool = true) -> Dictionary:
	var clean_progress := progress_flag.strip_edges()
	var clean_trained := trained_flag.strip_edges()
	if clean_progress.is_empty() or clean_trained.is_empty() or required <= 0 or amount <= 0:
		return {}
	if bool(narrative_flags.get(clean_trained, false)):
		return {"flags_set": {}, "progress": required, "required": required, "trained": true}
	var progress := mini(required, maxi(0, int(narrative_flags.get(clean_progress, 0))) + amount)
	var flags := {clean_progress: progress}
	if progress >= required:
		flags[clean_trained] = true
	if apply_now:
		for key in flags.keys():
			narrative_flags[str(key)] = flags[key]
	return {"flags_set": flags, "progress": progress, "required": required, "trained": progress >= required}


func crew_practice_rig_readout() -> Dictionary:
	return _crew_run_facade.crew_practice_rig_readout()


func crew_practice_rig_choices() -> Array:
	return _crew_run_facade.crew_practice_rig_choices()


func crew_practice_rig_session(window: String) -> Dictionary:
	return _crew_run_facade.crew_practice_rig_session(window)


func crew_rook_ride_status() -> Dictionary:
	return _crew_run_facade.crew_rook_ride_status()


func crew_rook_begin_ride() -> Dictionary:
	return _crew_run_facade.crew_rook_begin_ride()


func crew_rook_finish_ride() -> Dictionary:
	return _crew_run_facade.crew_rook_finish_ride()


func crew_mags_bench_status() -> Dictionary:
	return _crew_run_facade.crew_mags_bench_status()


func crew_action_index() -> int:
	return _crew_run_facade.crew_action_index()


func crew_play_actions(game_id: String, environment: Dictionary = current_environment) -> Array:
	return _crew_run_facade.crew_play_actions(game_id, environment)


func crew_play_activate(play_id: String, game_id: String, environment: Dictionary = current_environment) -> Dictionary:
	return _crew_run_facade.crew_play_activate(play_id, game_id, environment)


func crew_play_activate_with_external_rollback(play_id: String, game_id: String) -> Dictionary:
	return _crew_run_facade.crew_play_activate(play_id, game_id, current_environment, true)


func crew_play_host_authorizes(host_capability: Variant, environment: Dictionary, game_id: String, require_active_game: bool = true) -> bool:
	return _crew_run_facade.crew_play_host_authorizes(host_capability, environment, game_id, require_active_game)


func crew_play_active(play_id: String, environment: Dictionary = current_environment) -> bool:
	return _crew_run_facade.crew_play_active(play_id, environment)


func crew_play_active_status(game_id: String = "", environment: Dictionary = current_environment) -> Array:
	return _crew_run_facade.crew_play_active_status(game_id, environment)


func crew_heist_free_play_available() -> bool:
	return _crew_run_facade.crew_heist_free_play_available()


func crew_heist_consume_free_play() -> bool:
	return _crew_run_facade.crew_heist_consume_free_play()


func crew_play_effect_int(play_id: String, effect_key: String, fallback: int, environment: Dictionary = current_environment) -> int:
	return _crew_run_facade.crew_play_effect_int(play_id, effect_key, fallback, environment)


func crew_play_adjust_suspicion(amount: int, game_id: String, environment: Dictionary = current_environment) -> int:
	return _crew_run_facade.crew_play_adjust_suspicion(amount, game_id, environment)


func crew_play_adjust_detection_chance(chance: int, environment: Dictionary = current_environment) -> int:
	return _crew_run_facade.crew_play_adjust_detection_chance(chance, environment)


func crew_job_definition_pending(definition_id: String) -> bool:
	return _crew_run_facade.crew_job_definition_pending(definition_id)


func crew_close_rook_leads_event() -> void:
	_crew_run_facade.crew_close_rook_leads_event()


func crew_switch_intel_status() -> Dictionary:
	return _crew_run_facade.crew_switch_intel_status()


func crew_switch_reveal_candidates() -> Array:
	return _crew_run_facade.crew_switch_reveal_candidates()


func crew_switch_reveal_node(node_id: String) -> Dictionary:
	return _crew_run_facade.crew_switch_reveal_node(node_id)


func crew_rook_escort_available() -> bool:
	return _crew_run_facade.crew_rook_escort_available()


func crew_knuckles_stash_status() -> Dictionary:
	return _crew_run_facade.crew_knuckles_stash_status()


func crew_knuckles_stash_candidates() -> Array:
	return _crew_run_facade.crew_knuckles_stash_candidates()


func crew_knuckles_retrieve_candidates() -> Array:
	return _crew_run_facade.crew_knuckles_retrieve_candidates()


func crew_knuckles_stash_inventory_entry(inventory_index: int, expected_item_id: String) -> Dictionary:
	return _crew_run_facade.crew_knuckles_stash_inventory_entry(inventory_index, expected_item_id)


func crew_knuckles_retrieve_stash_entry(stash_index: int, expected_item_id: String) -> Dictionary:
	return _crew_run_facade.crew_knuckles_retrieve_stash_entry(stash_index, expected_item_id)


func triggered_event_pending(event_id: String) -> bool:
	var clean_id := event_id.strip_edges()
	if clean_id.is_empty():
		return false
	if str(active_triggered_event.get("event_id", "")) == clean_id:
		return true
	for entry_value in pending_triggered_events:
		if typeof(entry_value) == TYPE_DICTIONARY and str((entry_value as Dictionary).get("event_id", "")) == clean_id:
			return true
	return false


func _reconcile_crew_recruitment_perks() -> void:
	if crew_rook_escort_available():
		narrative_flags["rook_escort_punchline_back_room"] = true


func crew_standing() -> Dictionary:
	return _crew_run_facade.crew_standing()


func crew_heist_planning_status() -> Dictionary:
	return _crew_run_facade.crew_heist_planning_status()


func crew_heist_table_choices() -> Array:
	return _crew_run_facade.crew_heist_table_choices()


func crew_heist_prompt() -> Dictionary:
	return _crew_run_facade.crew_heist_prompt()


func crew_heist_live_table_choices() -> Array:
	return _crew_run_facade.crew_heist_live_table_choices()


func _crew_heist_decision_choices(decision_id: String, values: Array) -> Array:
	return _crew_run_facade._crew_heist_decision_choices(decision_id, values)


func crew_record_heist_event_result(result: Dictionary) -> Dictionary:
	return _crew_run_facade.crew_record_heist_event_result(result)


func crew_heist_event_action(hook: Dictionary, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_event_action(hook, host_capability)


func crew_heist_lock(plan_id: String, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_lock(plan_id, host_capability)


func _crew_heist_private_choices() -> Array:
	return _crew_run_facade._crew_heist_private_choices()


func crew_heist_observe_table(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_observe_table(host_capability)


func crew_heist_confront(member_id: String, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_confront(member_id, host_capability)


func crew_heist_hedge(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_hedge(host_capability)


func _crew_heist_met_members() -> Array:
	return _crew_run_facade._crew_heist_met_members()


func _crew_heist_route_contradiction(member_id: String) -> Dictionary:
	return _crew_run_facade._crew_heist_route_contradiction(member_id)


func crew_heist_abort(reason: String = "retreated", host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_abort(reason, host_capability)


func crew_heist_record_count_session(bet: int, heat_start: int, heat_peak: int, settled: bool = true, session_id: String = "", host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_record_count_session(bet, heat_start, heat_peak, settled, session_id, host_capability)


func crew_heist_begin_count_schedule(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_begin_count_schedule(host_capability)


func crew_heist_begin_count_swap_cart(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_begin_count_swap_cart(host_capability)


func crew_heist_record_whale_vouch(session_loss: int, entourage_beat: bool = true, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_record_whale_vouch(session_loss, entourage_beat, host_capability)


func _crew_heist_sync_whale_setup() -> void:
	_crew_run_facade._crew_heist_sync_whale_setup()


func _crew_heist_boundary_sync() -> bool:
	return _crew_run_facade._crew_heist_boundary_sync()


func crew_heist_begin_play(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_begin_play(host_capability)


func crew_heist_decide(decision_id: String, choice: String, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_decide(decision_id, choice, host_capability)


func crew_heist_play_round(round_data: Dictionary, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_play_round(round_data, host_capability)


func _crew_heist_finish_whale_exposure(state_value: Dictionary, round_index: int, hidden: Dictionary) -> Dictionary:
	return _crew_run_facade._crew_heist_finish_whale_exposure(state_value, round_index, hidden)


func _crew_heist_hidden_partial_payout(state: Dictionary) -> int:
	return _crew_run_facade._crew_heist_hidden_partial_payout(state)


func crew_heist_begin_interview(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_begin_interview(host_capability)


func crew_heist_resolve_interview(choice: String, host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_resolve_interview(choice, host_capability)


func crew_heist_begin_getaway(host_capability: Variant = null) -> Dictionary:
	return _crew_run_facade.crew_heist_begin_getaway(host_capability)


func _crew_heist_whale_attention_active() -> bool:
	return _crew_run_facade._crew_heist_whale_attention_active()


func _crew_heist_capture_whale_attention() -> bool:
	return _crew_run_facade._crew_heist_capture_whale_attention()


func _crew_heist_count_decision_due(state: Dictionary) -> String:
	return _crew_run_facade._crew_heist_count_decision_due(state)


func _crew_heist_live_lifeline_sequence(game_id: String, play: Dictionary) -> int:
	return _crew_run_facade._crew_heist_live_lifeline_sequence(game_id, play)


func _crew_heist_sync_count_window(state: Dictionary) -> Dictionary:
	return _crew_run_facade._crew_heist_sync_count_window(state)


func _crew_heist_at_designated_table(state: Dictionary) -> bool:
	return _crew_run_facade._crew_heist_at_designated_table(state)


func _crew_heist_sync_live_table_event(state: Dictionary) -> bool:
	return _crew_run_facade._crew_heist_sync_live_table_event(state)


func _remove_heist_live_table_event(environment: Dictionary) -> bool:
	if environment.is_empty():
		return false
	var event_ids := JsonCoerceScript._copy_array(environment.get("event_ids", []))
	var changed := event_ids.has("heist_live_table")
	event_ids.erase("heist_live_table")
	environment["event_ids"] = event_ids
	var resolved := JsonCoerceScript._copy_array(environment.get("resolved_event_ids", []))
	changed = changed or resolved.has("heist_live_table")
	resolved.erase("heist_live_table")
	environment["resolved_event_ids"] = resolved
	return changed


func _crew_heist_world_has_hook(hook_id: String) -> bool:
	return _crew_run_facade._crew_heist_world_has_hook(hook_id)


func _crew_heist_begin_setup_delivery(step: String, hold: bool) -> Dictionary:
	return _crew_run_facade._crew_heist_begin_setup_delivery(step, hold)


func _crew_heist_node_for_archetype(archetype_id: String) -> String:
	return _crew_run_facade._crew_heist_node_for_archetype(archetype_id)


func _crew_heist_getaway_target(plan_id: String, exit_choice: String = "") -> String:
	return _crew_run_facade._crew_heist_getaway_target(plan_id, exit_choice)


func _crew_heist_apply_delivery_resolution(run_id: String, succeeded: bool, resolution: Dictionary) -> bool:
	return _crew_run_facade._crew_heist_apply_delivery_resolution(run_id, succeeded, resolution)


func grievance_add(entry: Dictionary) -> Dictionary:
	var member_id := str(entry.get("member_id", "")).strip_edges()
	var kind := str(entry.get("kind", "")).strip_edges()
	if not CrewStateModelScript.MEMBER_IDS.has(member_id) or not CrewStateModelScript.GRIEVANCE_KINDS.has(kind):
		return {}
	if crew_grievance_ledger.size() >= CrewTurnModelScript.PRIVATE_GRIEVANCE_LIMIT or crew_grievance_sequence >= CrewTurnModelScript.PRIVATE_SEQUENCE_LIMIT:
		narrative_flags["crew_private_authority_error"] = "private_authority_capacity_exceeded"
		return {"ok": false, "reason": "private_authority_capacity_exceeded"}
	var grievance_id := str(entry.get("id", "")).strip_edges()
	if grievance_id.is_empty():
		grievance_id = "crew_grievance_%04d" % (crew_grievance_sequence + 1)
	var source_ref := str(entry.get("source_ref", "")).strip_edges()
	var weight := int(entry.get("weight", 1))
	var turn_recorded := int(entry.get("turn_recorded", _crew_action_index()))
	if grievance_id.to_utf8_buffer().size() > CrewTurnModelScript.PRIVATE_TEXT_BYTE_LIMIT or source_ref.to_utf8_buffer().size() > CrewTurnModelScript.PRIVATE_TEXT_BYTE_LIMIT \
			or weight < 1 or weight > CrewTurnModelScript.PRIVATE_SEQUENCE_LIMIT \
			or turn_recorded < 0 or turn_recorded > CrewTurnModelScript.PRIVATE_SEQUENCE_LIMIT:
		narrative_flags["crew_private_authority_error"] = "private_authority_capacity_exceeded"
		return {"ok": false, "reason": "private_authority_capacity_exceeded"}
	crew_grievance_sequence += 1
	var normalized := {
		"id": grievance_id,
		"member_id": member_id,
		"kind": kind,
		"weight": weight,
		"turn_recorded": turn_recorded,
		"source_ref": source_ref,
	}
	crew_grievance_ledger.append(normalized)
	return normalized.duplicate(true)


func crew_grievances(member_id: String = "") -> Array:
	return _crew_run_facade.crew_grievances(member_id)


func tell_learned(member_id: String) -> bool:
	return CrewPokerModelScript.learned(crew_pattern_memory, member_id)


func crew_record_pattern(member_id: String, state_key: String) -> bool:
	return _crew_run_facade.crew_record_pattern(member_id, state_key)


func crew_record_poker_session(member_ids: Array, session_swing: int) -> Dictionary:
	return _crew_run_facade.crew_record_poker_session(member_ids, session_swing)


func job_offer(job_definition: Dictionary, host_capability: RefCounted = null) -> Dictionary:
	if host_capability == null or host_capability != _crew_job_host_capability:
		return {}
	var definition := CrewStateModelScript.normalize_job_definition(job_definition)
	if definition.is_empty():
		return {}
	crew_job_sequence += 1
	var action_index := _crew_action_index()
	var instance_id := "%s:%04d" % [str(definition.get("id", "crew_job")), crew_job_sequence]
	var job := definition.duplicate(true)
	job["id"] = instance_id
	job["definition_id"] = str(definition.get("id", ""))
	job["status"] = "offered"
	job["outcome"] = ""
	job["offered_action"] = action_index
	job["expires_at_action"] = action_index + maxi(1, int(definition.get("expiry_in_actions", 1)))
	crew_jobs[instance_id] = job
	return _crew_job_public_projection(job)


func job_accept(job_id: String, host_capability: RefCounted = null) -> Dictionary:
	if host_capability == null or host_capability != _crew_job_host_capability:
		return {}
	var job := _crew_job(job_id)
	if str(job.get("status", "")) != "offered":
		return {}
	job["status"] = "accepted"
	job["accepted_action"] = _crew_action_index()
	crew_jobs[job_id] = job
	_scenario_publish_crew_job(job)
	return _crew_job_public_projection(job)


func job_activate(job_id: String, host_capability: RefCounted = null) -> Dictionary:
	if host_capability == null or host_capability != _crew_job_host_capability:
		return {}
	var job := _crew_job(job_id)
	if str(job.get("status", "")) != "accepted":
		return {}
	job["status"] = "active"
	job["active_action"] = _crew_action_index()
	crew_jobs[job_id] = job
	_scenario_publish_crew_job(job)
	return _crew_job_public_projection(job)


func job_resolve(job_id: String, outcome: String, host_capability: RefCounted = null) -> Dictionary:
	if host_capability == null or host_capability != _crew_job_host_capability:
		return {}
	var job := _crew_job(job_id)
	if job.is_empty() or not CrewStateModelScript.JOB_OUTCOMES.has(outcome):
		return {}
	if not ["accepted", "active"].has(str(job.get("status", ""))):
		return {}
	var member_id := str(job.get("member_id", ""))
	if outcome == "success":
		var rewards: Dictionary = job.get("rewards", {}) if typeof(job.get("rewards", {})) == TYPE_DICTIONARY else {}
		var posted_cash := maxi(0, int(rewards.get("cash", 0)))
		var payment := _crew_heist_job_payment(member_id, posted_cash, job_id)
		var cash_reward := maxi(0, int(payment.get("paid", posted_cash)))
		if cash_reward > 0:
			change_bankroll(cash_reward, true)
		var reputation_reward := CREW_PACKAGE_SUCCESS_REPUTATION if CrewDeliveryScheduleScript.is_package_kind(str(job.get("kind", ""))) else -1
		crew_add_trust(member_id, int(rewards.get("trust", 0)), "job:%s" % str(job.get("definition_id", "")), reputation_reward)
		if cash_reward != posted_cash:
			job["posted_cash"] = posted_cash
			job["paid_cash"] = cash_reward
			job["payment_note"] = "The board says $%d. The envelope holds $%d." % [posted_cash, cash_reward]
	else:
		var failure: Dictionary = job.get("failure", {}) if typeof(job.get("failure", {})) == TYPE_DICTIONARY else {}
		crew_add_trust(member_id, int(failure.get("trust", 0)), "job:%s:%s" % [str(job.get("definition_id", "")), outcome])
		var grievance_kind := str(failure.get("grievance_kind", "")).strip_edges()
		if not grievance_kind.is_empty():
			grievance_add({
				"member_id": member_id,
				"kind": grievance_kind,
				"weight": maxi(1, int(failure.get("grievance_weight", 1))),
				"source_ref": job_id,
			})
	job["status"] = "resolved"
	job["outcome"] = outcome
	job["resolved_action"] = _crew_action_index()
	crew_jobs[job_id] = job
	_scenario_publish_crew_job(job)
	return _crew_job_public_projection(job)


func _crew_heist_job_payment(member_id: String, posted_cash: int, job_id: String) -> Dictionary:
	return _crew_run_facade._crew_heist_job_payment(member_id, posted_cash, job_id)


func crew_job_board_offers() -> Array:
	return _crew_run_facade.crew_job_board_offers()


func crew_job_board_choices(payload: Dictionary = {}) -> Array:
	return _crew_run_facade.crew_job_board_choices(payload)


func crew_job_accept_definition(definition_id: String, offered_clock: int = -1) -> Dictionary:
	return _crew_run_facade.crew_job_accept_definition(definition_id, offered_clock)


func crew_record_game_result(result: Dictionary, deltas: Dictionary) -> Dictionary:
	return _crew_run_facade.crew_record_game_result(result, deltas)


func _crew_heist_record_settled_game(game_id: String, venue_id: String, result: Dictionary, deltas: Dictionary) -> void:
	_crew_run_facade._crew_heist_record_settled_game(game_id, venue_id, result, deltas)


func _crew_heist_whale_vouch_table_active(venue_id: String) -> bool:
	return _crew_run_facade._crew_heist_whale_vouch_table_active(venue_id)


func _crew_heist_whale_expected_game(state: Dictionary) -> String:
	return _crew_run_facade._crew_heist_whale_expected_game(state)


func _crew_heist_record_whale_pending_fact(game_id: String, facts: Dictionary) -> void:
	_crew_run_facade._crew_heist_record_whale_pending_fact(game_id, facts)


func _crew_heist_whale_result_facts(game_id: String, result: Dictionary) -> Dictionary:
	return _crew_run_facade._crew_heist_whale_result_facts(game_id, result)


func _crew_heist_game_result_is_settled(game_id: String, result: Dictionary) -> bool:
	return _crew_run_facade._crew_heist_game_result_is_settled(game_id, result)


func crew_stake_horse_loss_choices() -> Array:
	return _crew_run_facade.crew_stake_horse_loss_choices()


func crew_resolve_stake_horse_loss(choice_id: String) -> Dictionary:
	return _crew_run_facade.crew_resolve_stake_horse_loss(choice_id)


func crew_collection_choices() -> Array:
	return _crew_run_facade.crew_collection_choices()


func crew_resolve_collection(choice_id: String) -> Dictionary:
	return _crew_run_facade.crew_resolve_collection(choice_id)


func _pending_crew_job(kind: String, payload_flag: String) -> Dictionary:
	for job_value in crew_jobs.values():
		if typeof(job_value) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = job_value
		if str(job.get("status", "")) == "active" and str(job.get("kind", "")) == kind and bool(JsonCoerceScript._copy_dict(job.get("payload", {})).get(payload_flag, false)):
			return job.duplicate(true)
	return {}


func _crew_add_room_event(event_id: String) -> void:
	_crew_run_facade._crew_add_room_event(event_id)


func resolve_crew_favor_delivery_job(choice_id: String, authored_consequences: Dictionary = {}, offered_clock: int = -1) -> Dictionary:
	if delivery_has_active_run():
		return {"ok": false, "message": "Finish your current delivery before taking another package."}
	if not crew_delivery_request_context_valid(): return {"ok": false, "message": "A package request requires outstanding deliveries and Crew present here."}
	if not triggered_event_pending("crew_favor_delivery") and not crew_package_solicitation_available(): return {"ok": false, "message": "The Crew waits six game hours before another package request."}
	if not choice_id in ["run_package", "run_package_after_miss", "refuse", "refuse_after_miss"]: return {"ok": false, "message": "That package response is unavailable."}
	if choice_id.ends_with("_after_miss") != bool(narrative_flags.get("crew_delivery_post_miss", false)): return {"ok": false, "message": "The package request has changed. Read the current offer."}
	var accepting := choice_id in ["run_package", "run_package_after_miss"]
	var preview := delivery_crew_offer("crew_favor_delivery", offered_clock) if accepting else {}
	if accepting and not bool(preview.get("ok", false)): return preview
	narrative_flags["crew_package_next_offer_clock"] = game_clock_minutes + CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	var offered := job_offer(CrewStateModelScript.job_definition("crew_favor_delivery"), _crew_job_host_capability)
	var job_id := str(offered.get("id", ""))
	if job_id.is_empty() or job_accept(job_id, _crew_job_host_capability).is_empty() or job_activate(job_id, _crew_job_host_capability).is_empty():
		return {}
	if not accepting:
		return job_resolve(job_id, "failed", _crew_job_host_capability)
	var favor_spec := JsonCoerceScript._copy_dict(preview.get("spec", {}))
	favor_spec.merge({
		"run_id": "crew_favor_delivery",
		"job_id": job_id,
		"source_event_id": "crew_favor_delivery",
		"attempt": int(offered.get("offered_action", 0)),
		"deadline_kind": DeliveryRunModelScript.DEADLINE_CLOCK,
		"deadline_minutes": 180,
		"initial_cargo_state": DeliveryRunModelScript.CARGO_CARRIED,
		"cargo_id": "crew_package",
		"cargo_label": "The Package",
		"cargo_heat_per_travel": 0,
		"consumer_payload": _delivery_event_consumer_payload(authored_consequences),
	}, true)
	(favor_spec["consumer_payload"] as Dictionary)["meeting_windows"] = JsonCoerceScript._copy_dict((preview.get("spec", {}) as Dictionary).get("consumer_payload", {})).get("meeting_windows", [])
	var started := delivery_begin_package(favor_spec)
	if not bool(started.get("ok", false)):
		job_resolve(job_id, "failed", _crew_job_host_capability)
	else:
		narrative_flags["crew_favor_pending"] = false
	return started


func crew_package_scene_allows_offer(environment: Dictionary = {}) -> bool:
	var scene := current_environment if environment.is_empty() else environment
	if is_terminal() or is_tutorial_run() or bool(scene.get("environment_test", false)): return false
	if str(active_delivery_run.get("status", "")) == "resolved" and not bool(active_delivery_run.get("world_applied", true)): return false
	if bool(narrative_flags.get("grand_casino_showdown_active", false)) or bool(narrative_flags.get("grand_casino_showdown_pending", false)) or grand_casino_duel_active(scene): return false
	if closing_time_active(): return false
	if str(crew_heist_state.get("status", "")) in ["setup", "play", "interview", "getaway"]: return false
	if not active_triggered_event.is_empty() and str(active_triggered_event.get("event_id", "")) != "crew_favor_delivery": return false
	return true


func crew_package_solicitation_available(environment: Dictionary = {}) -> bool:
	return not delivery_has_active_run() and crew_delivery_request_context_valid(environment) and game_clock_minutes >= int(narrative_flags.get("crew_package_next_offer_clock", 0))


func _crew_package_hourly_attempt() -> bool:
	if not crew_package_solicitation_available() or triggered_event_pending("crew_favor_delivery"): return false
	if game_clock_minutes < int(narrative_flags.get("crew_package_next_attempt_clock", 0)): return false
	var hour := int(floor(float(game_clock_minutes) / 60.0))
	if hour <= int(narrative_flags.get("crew_package_last_attempt_hour", -1)): return false
	var stream_seed := text_to_seed("%s|crew_package_hourly" % seed_text)
	var rng := RngStream.new()
	rng.configure(stream_seed, int(narrative_flags.get("crew_package_offer_rng_state", stream_seed)))
	var roll := rng.randi_range(1, 100)
	narrative_flags["crew_package_offer_rng_state"] = rng.state_value
	narrative_flags["crew_package_last_attempt_hour"] = hour
	narrative_flags["crew_package_next_attempt_clock"] = game_clock_minutes + 60
	narrative_flags["crew_package_last_attempt_roll"] = roll
	return roll <= 25


func crew_delivery_obligation_count() -> int:
	return maxi(0, int(narrative_flags.get("crew_delivery_obligations", 0)))


func crew_delivery_request_context_valid(environment: Dictionary = {}) -> bool:
	if crew_delivery_obligation_count() <= 0: return false
	var scene := current_environment if environment.is_empty() else environment
	var present := not crew_present_member_ids(scene).is_empty() or JsonCoerceScript._copy_array(scene.get("lender_hooks", [])).has(CREW_LENDER_ID)
	if not present:
		var events := JsonCoerceScript._copy_array(scene.get("event_ids", []))
		var retired := JsonCoerceScript._copy_array(scene.get("resolved_event_ids", []))
		for member_id in CrewStateModelScript.MEMBER_IDS:
			var event_id := str(CrewRecruitmentModelScript.member_definition(str(member_id)).get("event_id", ""))
			if not event_id.is_empty() and events.has(event_id) and not retired.has(event_id):
				present = true
				break
	return present and crew_package_scene_allows_offer(scene)


func _migrate_crew_delivery_obligations() -> void:
	if int(narrative_flags.get("crew_delivery_rules_version", 0)) >= 1: return
	var obligations := 0
	var known_borrows := 0
	var unknown_borrow_count := false
	var unknown_completion_credit := false
	var legacy_blackjack_marker := false
	var locations: Array = []
	var retained_debt: Array = []
	for value in debt:
		var entry := JsonCoerceScript._copy_dict(value)
		if str(entry.get("lender_id", "")) != CREW_LENDER_ID:
			retained_debt.append(value)
			continue
		if str(entry.get("id", "")).begins_with("crew_blackjack_backoff:"):
			legacy_blackjack_marker = true
			continue
		if str(entry.get("status", "active")) not in ["active", "overdue", "favor_due"] or int(entry.get("balance", 0)) <= 0: continue
		var recorded_loans := maxi(0, int(entry.get("loan_count", 0)))
		known_borrows += recorded_loans
		if str(entry.get("debt_kind", "")) == "favor":
			var remaining := maxi(0, int(entry.get("balance", 0)))
			obligations += mini(recorded_loans * 2, recorded_loans + remaining) if recorded_loans > 0 else remaining
		else:
			obligations += recorded_loans * 2 if recorded_loans > 0 else 1
			unknown_completion_credit = true
		unknown_borrow_count = unknown_borrow_count or recorded_loans == 0
		for location in DebtLedger.unique_lender_source_locations(entry, {}):
			if not locations.has(location): locations.append(location)
	debt = retained_debt
	var favor_route := str(active_delivery_run.get("run_id", "")) == "crew_favor_delivery"
	var pending_route := favor_route and (delivery_has_active_run() or not bool(active_delivery_run.get("world_applied", true)))
	if pending_route and obligations == 0:
		if legacy_blackjack_marker:
			narrative_flags["crew_delivery_legacy_nonloan_job"] = str(active_delivery_run.get("job_id", ""))
		else:
			obligations = 1
			unknown_borrow_count = true
	var last_missed := CrewDeliveryScheduleScript.is_crew_route(active_delivery_run) and str(active_delivery_run.get("status", "")) == "resolved" and str(JsonCoerceScript._copy_dict(active_delivery_run.get("resolution", {})).get("reason", "")) == "deadline"
	narrative_flags["crew_delivery_rules_version"] = 1
	narrative_flags["crew_delivery_obligations"] = obligations
	narrative_flags["crew_delivery_borrow_count"] = known_borrows
	narrative_flags["crew_delivery_loan_locations"] = locations if obligations > 0 else []
	narrative_flags["crew_delivery_post_miss"] = obligations > 0 and last_missed
	narrative_flags["crew_delivery_migration"] = {"recorded_open_borrows": known_borrows, "historical_count_scope": "Open markers only; cleared borrowing history is not reconstructed.", "unknown_historical_borrow_count": unknown_borrow_count, "unknown_prior_completion_credit": unknown_completion_credit, "outstanding_deliveries": obligations}
	narrative_flags["crew_favor_pending"] = false
	narrative_flags["crew_marker_converted_to_cash"] = false
	for index in range(pending_triggered_events.size() - 1, -1, -1):
		if str(JsonCoerceScript._copy_dict(pending_triggered_events[index]).get("event_id", "")) == "crew_favor_delivery": pending_triggered_events.remove_at(index)
	if str(active_triggered_event.get("event_id", "")) == "crew_favor_delivery": active_triggered_event = {}
	if obligations > 0 and str(active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP] and str(active_delivery_run.get("status", "")) == "resolved" and not pending_route:
		narrative_flags["crew_package_next_offer_clock"] = maxi(int(narrative_flags.get("crew_package_next_offer_clock", 0)), game_clock_minutes + CREW_PACKAGE_OFFER_COOLDOWN_MINUTES)


func delivery_crew_offer(definition_id: String, offered_clock: int = -1) -> Dictionary:
	return _delivery_run_facade.delivery_crew_offer(definition_id, offered_clock)


func delivery_timing_text() -> String:
	return _delivery_run_facade.delivery_timing_text()


func _delivery_event_consumer_payload(consequences: Dictionary) -> Dictionary:
	return _delivery_run_facade._delivery_event_consumer_payload(consequences)


func _new_numbers_model() -> NumbersModel:
	if _numbers_host_capability == null:
		_numbers_host_capability = RefCounted.new()
	var model: NumbersModel = NumbersModelScript.new()
	model.bind_host_capability(_numbers_host_capability)
	return model


func numbers_status() -> Dictionary:
	if numbers_state == null:
		return {}
	return numbers_state.status()


func numbers_recent_slips() -> Array:
	return numbers_state.recent_slips_public() if numbers_state != null else []


func numbers_desk_status() -> Dictionary:
	return NumbersDesk.desk_status(self)


func numbers_silas_status() -> Dictionary:
	return NumbersDesk.silas_status(self)


func numbers_silas_is_here() -> bool:
	return _numbers_silas_is_here_in_environment(current_environment)


func _numbers_silas_is_here_in_environment(environment: Dictionary) -> bool:
	if town_state == null:
		return false
	var physical_node_id: String = str(environment.get("world_node_id", "")).strip_edges()
	if physical_node_id.is_empty() and is_same(environment, current_environment):
		physical_node_id = current_world_node_id()
	if physical_node_id.is_empty():
		return false
	return town_state.traveler_node("silas_snitch") == physical_node_id


func numbers_buy_slip(digits: String, stake: int, play_type: String) -> Dictionary:
	return NumbersDesk.buy_slip(self, digits, stake, play_type)


func numbers_buy_silas_tip(today_number: bool = false) -> Dictionary:
	return NumbersDesk.buy_silas_tip(self, today_number)


func numbers_begin_collection_route() -> Dictionary:
	return NumbersDesk.begin_collection_route(self)


func numbers_begin_fix_bribe() -> Dictionary:
	return NumbersDesk.begin_fix_bribe(self)


func numbers_fix_allocate(allocations: Dictionary) -> Dictionary:
	return NumbersDesk.fix_allocate(self, allocations)


func delivery_begin_package(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade.delivery_begin_package(spec)


func delivery_begin_multi_stop(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade.delivery_begin_multi_stop(spec)


func delivery_begin_hold(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade.delivery_begin_hold(spec)


func delivery_begin_getaway(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade.delivery_begin_getaway(spec)


func _delivery_begin(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade._delivery_begin(spec)


func delivery_has_active_run() -> bool:
	return _delivery_run_facade.delivery_has_active_run()


func delivery_snapshot() -> Dictionary:
	return _delivery_run_facade.delivery_snapshot()


func delivery_physical_interactions() -> Array:
	return _delivery_run_facade.delivery_physical_interactions()


func delivery_top_actions() -> Array:
	return _delivery_run_facade.delivery_top_actions()


func delivery_apply_physical_action(verb: String, idempotency_key: String) -> Dictionary:
	return _delivery_run_facade.delivery_apply_physical_action(verb, idempotency_key)


func _delivery_host_context(node_id: String, destination_node_id: String, target_id: String, place_id: String, cover_id: String, signal_id: String, reason: String) -> Dictionary:
	return _delivery_run_facade._delivery_host_context(node_id, destination_node_id, target_id, place_id, cover_id, signal_id, reason)


func _delivery_physical_action_message(verb: String) -> String:
	return _delivery_run_facade._delivery_physical_action_message(verb)


func delivery_arrival_interaction() -> Dictionary:
	return _delivery_run_facade.delivery_arrival_interaction()


func delivery_complete_handoff(node_id: String = "", library: ContentLibrary = null) -> Dictionary:
	return _delivery_run_facade.delivery_complete_handoff(node_id, library)


func _delivery_pending_target_at(node_id: String) -> Dictionary:
	return _delivery_run_facade._delivery_pending_target_at(node_id)


func delivery_resolve_travel_arrival(route: Dictionary = {}, route_risk: Dictionary = {}) -> Dictionary:
	return _delivery_run_facade.delivery_resolve_travel_arrival(route, route_risk)


func delivery_map_layer() -> Dictionary:
	return _delivery_run_facade.delivery_map_layer()


func _delivery_resolve_targets(spec: Dictionary) -> Dictionary:
	return _delivery_run_facade._delivery_resolve_targets(spec)


func _delivery_target_is_home(node: Dictionary) -> bool:
	return _delivery_run_facade._delivery_target_is_home(node)


func _delivery_contact_label(node: Dictionary) -> String:
	return _delivery_run_facade._delivery_contact_label(node)


func _delivery_add_inventory_cargo() -> void:
	_delivery_run_facade._delivery_add_inventory_cargo()


func _delivery_remove_inventory_cargo() -> void:
	_delivery_run_facade._delivery_remove_inventory_cargo()


func _delivery_scenario_law_pressure(node_ids: Array) -> int:
	return _delivery_run_facade._delivery_scenario_law_pressure(node_ids)


func _delivery_arrival_security_heat() -> int:
	return _delivery_run_facade._delivery_arrival_security_heat()


func _apply_delivery_resolution(expected_receipt: Dictionary = {}, materialize_adapter: bool = true) -> Dictionary:
	if active_delivery_run.is_empty() or str(active_delivery_run.get("status", "")) != "resolved":
		return {"ok": true, "inactive": true, "errors": []}
	if bool(active_delivery_run.get("world_applied", false)):
		var checkpoint := DeliveryRunModelScript.closed_checkpoint(active_delivery_run)
		var applied_instance := str(active_delivery_run.get("job_id", "")).strip_edges()
		if applied_instance.is_empty(): applied_instance = str(active_delivery_run.get("run_id", "")).strip_edges()
		var applied_owner := world_sequence_owner_for_public_instance("delivery_handoff", applied_instance)
		var applied_entry := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(applied_owner, {}))
		if checkpoint.is_empty() and not applied_owner.is_empty() and not applied_entry.is_empty():
			return {"ok": false, "errors": ["mounted applied delivery is missing its closed checkpoint"]}
		if not checkpoint.is_empty():
			var checkpoint_token := str(checkpoint.get("owner_token", ""))
			var materialized := world_sequence_materialize_delivery_checkpoint(checkpoint_token)
			if not bool(materialized.get("ok", false)): return materialized
		var retried := _retry_delivery_world_sequence_lifecycle()
		if not bool(retried.get("ok", false)): return retried
		return {"ok": true, "replayed": true, "public_result": JsonCoerceScript._copy_dict(checkpoint.get("public_result", {})), "errors": []}
	var resolution := JsonCoerceScript._copy_dict(active_delivery_run.get("resolution", {}))
	_delivery_remove_inventory_cargo()
	var succeeded := str(resolution.get("outcome", "")) == "success"
	var reason := str(resolution.get("reason", "failed"))
	var job_id := str(active_delivery_run.get("job_id", ""))
	var run_id := str(active_delivery_run.get("run_id", ""))
	var public_instance_token := job_id if not job_id.is_empty() else run_id
	var owner_token := world_sequence_owner_for_public_instance("delivery_handoff", public_instance_token)
	var live_entry := JsonCoerceScript._copy_dict(JsonCoerceScript._copy_dict(current_environment.get(CrewWorldSequenceAdapterScript.CONTAINER_KEY, {})).get(owner_token, {}))
	var mounted := not owner_token.is_empty() and not live_entry.is_empty()
	var outcome_id := "delivered" if succeeded else ("abandoned" if reason == "abandoned" else "expired")
	var owner_cause := WorldSequences.delivery_owner_cause(self, owner_token, outcome_id) if mounted else {}
	var receipt := expected_receipt.duplicate(true)
	if mounted:
		var preview := CrewWorldSequenceAdapterScript.preview_outcome(current_environment, owner_token, WorldSequences.definition(self, owner_token), outcome_id, owner_cause)
		if not bool(preview.get("ok", false)): return preview
		var trusted_receipt := JsonCoerceScript._copy_dict(preview.get("receipt", {}))
		if not receipt.is_empty() and receipt != trusted_receipt:
			return {"ok": false, "errors": ["delivery consequence preview changed before commit"]}
		receipt = trusted_receipt
	var rollback_run := to_dict()
	var rollback_environment := current_environment.duplicate(true)
	var rollback_world_map := world_map.duplicate(true)
	var rollback_room_states := grand_casino_room_states.duplicate(true)
	var payload := JsonCoerceScript._copy_dict(active_delivery_run.get("consumer_payload", {}))
	var effects := JsonCoerceScript._copy_dict(payload.get("success" if succeeded else "failure", {}))
	var cash := maxi(0, int(effects.get("cash", 0)))
	if succeeded and bool(resolution.get("clean", false)) and bool(resolution.get("fast", false)):
		cash += maxi(0, int(effects.get("clean_speed_bonus_cash", 0)))
	if cash > 0:
		change_bankroll(cash, true)
	var heat := maxi(0, int(effects.get("heat", 0)))
	if reason == "abandoned":
		heat = 0
	if heat > 0:
		add_suspicion("delivery:%s" % reason, heat, "contraband", true, {"run_id": str(active_delivery_run.get("run_id", ""))}, true)
	for flag_value in JsonCoerceScript._copy_dict(effects.get("flags", {})).keys():
		narrative_flags[str(flag_value)] = JsonCoerceScript._copy_dict(effects.get("flags", {})).get(flag_value)
	if not job_id.is_empty():
		var job_result := job_resolve(job_id, "success" if succeeded else "failed", _crew_job_host_capability)
		var payment_note := str(job_result.get("payment_note", "")).strip_edges()
		if not payment_note.is_empty():
			active_delivery_run["receipt"] = {
				"posted_cash": int(job_result.get("posted_cash", 0)),
				"paid_cash": int(job_result.get("paid_cash", 0)),
				"payment_note": payment_note,
			}
	if run_id.begins_with("heist:"):
		if not _crew_heist_apply_delivery_resolution(run_id, succeeded, resolution):
			from_dict(rollback_run)
			current_environment = rollback_environment
			world_map = rollback_world_map
			grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["crew heist live-table membership reconciliation failed during delivery resolution"]}
	if run_id.begins_with("crew_collection:"):
		var collection_job_id := run_id.trim_prefix("crew_collection:")
		var collection_job := _crew_job(collection_job_id)
		if not collection_job.is_empty() and str(collection_job.get("status", "")) == "active":
			if succeeded:
				var collection_payload := JsonCoerceScript._copy_dict(collection_job.get("payload", {}))
				collection_payload["press_choice_pending"] = true
				collection_job["payload"] = collection_payload
				crew_jobs[collection_job_id] = collection_job
				_crew_add_room_event("crew_collection_press")
			else:
				job_resolve(collection_job_id, "failed", _crew_job_host_capability)
	if numbers_state != null:
		if run_id.begins_with("numbers_collection:"):
			numbers_state.resolve_collection(succeeded, reason, resolution)
			if not succeeded and reason == "abandoned":
				grievance_add({"member_id": "crew_lucky", "kind": "job_abandoned", "weight": 1, "source_ref": str(active_delivery_run.get("job_id", run_id))})
		elif run_id.begins_with("numbers_fix_bribe:"):
			numbers_state.fix_record_bribe(succeeded, resolution)
	if CrewDeliveryScheduleScript.is_crew_route(active_delivery_run):
		if succeeded and run_id == "crew_favor_delivery" and crew_delivery_obligation_count() <= 0 and str(narrative_flags.get("crew_delivery_legacy_nonloan_job", "")) != job_id:
			from_dict(rollback_run)
			current_environment = rollback_environment
			world_map = rollback_world_map
			grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["successful Crew delivery has no outstanding obligation"]}
		narrative_flags["crew_delivery_post_miss"] = not succeeded
		if succeeded and crew_delivery_obligation_count() > 0:
			narrative_flags["crew_delivery_obligations"] = crew_delivery_obligation_count() - 1
			if crew_delivery_obligation_count() == 0:
				narrative_flags["crew_delivery_loan_locations"] = []
				narrative_flags["crew_marker_clear"] = true
		narrative_flags["crew_favor_pending"] = false
	if str(active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		narrative_flags["crew_package_next_offer_clock"] = game_clock_minutes + CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	if not succeeded and reason == "deadline" and str(active_delivery_run.get("mode", "")) in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		var failure_text := "Missed delivery: %s. The package is lost; no payment." % delivery_timing_text()
		var failed_job := _crew_job(job_id)
		var configured_failure := JsonCoerceScript._copy_dict(failed_job.get("failure", {}))
		if not configured_failure.is_empty(): failure_text += " Crew trust %+d; the missed job is recorded." % int(configured_failure.get("trust", 0))
		if heat > 0: failure_text += " Heat +%d." % heat
		active_delivery_run["receipt"] = {"failure_message": failure_text}
		log_story({"type": "delivery_missed_window", "message": failure_text})
	var reporting_mode := str(active_delivery_run.get("mode", ""))
	if reporting_mode in [DeliveryRunModelScript.MODE_PACKAGE, DeliveryRunModelScript.MODE_MULTI_STOP]:
		var reporting_key := "profile_delivery_runs_completed" if succeeded else "profile_delivery_packages_lost"
		narrative_flags[reporting_key] = maxi(0, int(narrative_flags.get(reporting_key, 0))) + 1
	var delivery_receipt := JsonCoerceScript._copy_dict(active_delivery_run.get("receipt", {}))
	var public_result := {"ok": true, "resolved": true, "message": str(delivery_receipt.get("payment_note", "The package changes hands. Nothing else does.")) if succeeded else str(delivery_receipt.get("failure_message", "The delivery failed."))}
	if not succeeded: public_result["outcome"] = outcome_id
	if mounted:
		var checkpointed := DeliveryRunModelScript.commit_closed_checkpoint(active_delivery_run, WorldSequences.delivery_binding(receipt), public_result)
		if not bool(checkpointed.get("ok", false)):
			from_dict(rollback_run)
			current_environment = rollback_environment
			world_map = rollback_world_map
			grand_casino_room_states = rollback_room_states
			return checkpointed
		active_delivery_run = JsonCoerceScript._copy_dict(checkpointed.get("state", {}))
		if materialize_adapter:
			var confirmed := CrewWorldSequenceAdapterScript.confirm_outcome(current_environment, owner_token, WorldSequences.definition(self, owner_token), receipt, owner_cause)
			if not bool(confirmed.get("ok", false)):
				return confirmed
			WorldSequences.refresh_registration(self, owner_token, false)
	else:
		active_delivery_run["world_applied"] = true
	var lifecycle_reason := "expired" if reason == "deadline" else ("abandoned" if reason == "abandoned" else "")
	if not lifecycle_reason.is_empty() and mounted:
		active_delivery_run["world_sequence_lifecycle_retry"] = {"owner_token": owner_token, "outcome": lifecycle_reason}
		var lifecycle := _retry_delivery_world_sequence_lifecycle()
		if not bool(lifecycle.get("ok", false)): return lifecycle
	var count_setup_tuning := JsonCoerceScript._copy_dict(CrewHeistModelScript.plan(CrewHeistModelScript.PLAN_COUNT).get("setup", {}))
	if succeeded and bool(count_setup_tuning.get("chain_setup", false)):
		var chained_result := {}
		if run_id == "heist:%s:schedule" % CrewHeistModelScript.PLAN_COUNT:
			chained_result = crew_heist_begin_count_swap_cart(_crew_heist_host_capability)
		elif run_id == "heist:%s:swap_cart" % CrewHeistModelScript.PLAN_COUNT:
			chained_result = crew_heist_begin_play(_crew_heist_host_capability)
		if not chained_result.is_empty() and not bool(chained_result.get("ok", false)):
			from_dict(rollback_run)
			current_environment = rollback_environment
			world_map = rollback_world_map
			grand_casino_room_states = rollback_room_states
			return {"ok": false, "errors": ["completed Count setup could not advance its chained next stage"]}
	return {"ok": true, "public_result": public_result, "errors": []}


func _retry_delivery_world_sequence_lifecycle() -> Dictionary:
	var retry := JsonCoerceScript._copy_dict(active_delivery_run.get("world_sequence_lifecycle_retry", {}))
	if retry.is_empty(): return {"ok": true, "inactive": true, "errors": []}
	var owner_token := str(retry.get("owner_token", ""))
	var outcome_id := str(retry.get("outcome", ""))
	if owner_token.is_empty() or outcome_id not in ["expired", "abandoned"]:
		return {"ok": false, "errors": ["delivery world-sequence lifecycle retry authority is invalid"]}
	var matching_receipt: Dictionary = {}
	for outcome_value in world_sequence_pending_outcomes(owner_token):
		var outcome := JsonCoerceScript._copy_dict(outcome_value)
		if str(outcome.get("channel_id", "")) == "delivery_handoff" and str(outcome.get("outcome", "")) == outcome_id:
			matching_receipt = outcome
			break
	if matching_receipt.is_empty():
		var sync_result := world_sequence_sync_owner(owner_token, false, outcome_id)
		if not bool(sync_result.get("ok", false)): return sync_result
		for outcome_value in world_sequence_pending_outcomes(owner_token):
			var outcome := JsonCoerceScript._copy_dict(outcome_value)
			if str(outcome.get("channel_id", "")) == "delivery_handoff" and str(outcome.get("outcome", "")) == outcome_id:
				matching_receipt = outcome
				break
	if matching_receipt.is_empty():
		return {"ok": false, "errors": ["delivery world-sequence lifecycle outcome receipt was not emitted"]}
	var consumed := world_sequence_consume_delivery_outcome(owner_token, str(matching_receipt.get("receipt_id", "")), current_world_node_id())
	if bool(consumed.get("ok", false)):
		active_delivery_run.erase("world_sequence_lifecycle_retry")
	return consumed


func _migrate_legacy_streets_run(legacy_state: Dictionary) -> void:
	var legacy_status := str(legacy_state.get("status", "")).strip_edges()
	if legacy_status.is_empty():
		return
	var job_id := str(legacy_state.get("job_id", "")).strip_edges()
	if not job_id.is_empty():
		var job := _crew_job(job_id)
		if not job.is_empty() and str(job.get("status", "")) != "resolved":
			job["status"] = "resolved"
			job["outcome"] = "migration_closed"
			job["resolved_action"] = _crew_action_index()
			crew_jobs[job_id] = job
	var route_id := str(legacy_state.get("route_id", ""))
	if numbers_state != null and route_id.begins_with("numbers_collection:") and str(numbers_state.collection_state.get("status", "")) == "active":
		numbers_state.resolve_collection(false, "migration_closed", {})
	elif numbers_state != null and route_id.begins_with("numbers_fix_bribe:"):
		numbers_state.fix_record_bribe(false, {"reason": "migration_closed"})
	narrative_flags["delivery_legacy_board_migrated"] = true
	log_story({
		"type": "delivery_migration",
		"message": "An old street-board route was closed cleanly during save migration.",
		"legacy_route_id": route_id,
		"job_id": job_id,
	})
	print("RUN_SAVE_MIGRATION active_streets_run closed; synthetic geography is no longer supported.")


func economy() -> String:
	return economic_state


func travel_route_status(route_data: Dictionary) -> Dictionary:
	return TravelRoutes.status(self, route_data)


func travel_scouting_level() -> int:
	var item_level := maxi(0, item_effect_total("travel_scouting_level", "travel"))
	var service_level := 1 if bool(narrative_flags.get("route_scouting_active", false)) else 0
	return maxi(item_level, service_level)


func travel_option_bonus() -> int:
	return maxi(0, item_effect_total("travel_option_bonus", "travel"))


func travel_route_preview(route_data: Dictionary, destination_archetype: Dictionary, destination_environment: Dictionary = {}, full_preview: bool = false) -> Dictionary:
	return TravelRoutes.preview(self, route_data, destination_archetype, destination_environment, full_preview)


func travel_route_risk_preview(route_data: Dictionary) -> Dictionary:
	return TravelRoutes.risk_preview(self, route_data)


func travel_route_risk(route_data: Dictionary, route_id: String = "") -> Dictionary:
	return TravelRoutes.risk(self, route_data, route_id)


func current_travel_lock_remaining() -> int:
	if current_environment.is_empty():
		return 0
	return maxi(0, int(current_environment.get("travel_lock_remaining", 0)))


func sweep_wait_action_status() -> Dictionary:
	var remaining := current_travel_lock_remaining()
	var visible := remaining > 0 and str(current_environment.get("travel_lock_source", "")) == "police_sweep" and not is_terminal()
	return {
		"id": "wait_out_police_sweep",
		"label": "Wait out the sweep",
		"visible": visible,
		"enabled": visible,
		"remaining_actions": remaining if visible else 0,
		"action_cost": 1 if visible else 0,
	}


func perform_sweep_wait_action() -> Dictionary:
	return TravelRoutes.perform_sweep_wait_action(self)


func weather_now() -> String:
	return town_state.weather_now() if town_state != null else "clear"


func day_type() -> String:
	return town_state.day_type() if town_state != null else "midweek"


func active_happenings() -> Array:
	return town_state.active_happenings() if town_state != null else []


func town_snapshot() -> Dictionary:
	return town_state.snapshot() if town_state != null else {}


func crew_capability_active(capability_id: String) -> bool:
	return _crew_run_facade.crew_capability_active(capability_id)


func sweep_status() -> Dictionary:
	if town_state == null:
		return {}
	return town_state.sweep_status(_world1_host_capability, crew_capability_active("sweep_intel"))


func sweep_map_marker() -> Dictionary:
	if town_state == null:
		return {}
	return town_state.sweep_map_marker(_world1_host_capability, crew_capability_active("sweep_intel"))


func report_sweep_intel_at_boundary() -> Dictionary:
	if town_state == null:
		return {}
	return town_state.report_sweep_intel_at_boundary(_world1_host_capability, crew_capability_active("sweep_intel"))


func swept_window(node_id: String = "") -> Dictionary:
	if town_state == null:
		return {}
	var target := node_id.strip_edges()
	if target.is_empty():
		target = current_world_node_id()
	return town_state.swept_window(target)


func town_status_line() -> String:
	return town_state.status_line() if town_state != null else "Clear outside Â· Midweek"


func configure_town_world(map_data: Dictionary, initialize_discovery_facts: bool = true) -> void:
	if town_state != null:
		town_state.configure_world(map_data, initialize_discovery_facts)
		if initialize_discovery_facts:
			_register_numbers_discovery_rumors()


func _register_numbers_discovery_rumors() -> void:
	if rumor_fact("numbers_stagger:gas_late").is_empty():
		register_rumor_fact("numbers_whisper", "numbers_stagger:gas_late", {
			"target_node_id": "gas_station_casino", "source_id": "numbers_staggered_close", "fact_detail": "the gas book writes two ticks after the Punchline posts", "numbers_knowledge_fragment": true,
		})
	if rumor_fact("numbers_stagger:corner_late").is_empty():
		register_rumor_fact("numbers_whisper", "numbers_stagger:corner_late", {
			"target_node_id": "corner_store", "source_id": "numbers_staggered_close", "fact_detail": "the corner jar stays open four ticks past the first post", "numbers_knowledge_fragment": true,
		})


func seed_scenario_for_node(node_id: String, scenario: Dictionary) -> bool:
	return town_state != null and town_state.seed_scenario_for_node(node_id, scenario)


func remember_seeded_scenario_validation(node_id: String) -> void:
	var definition := _seeded_scenario_definition_for_node_readonly(node_id)
	if definition.is_empty() or bool(definition.get(ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER, false)):
		return
	var validated := definition.duplicate(false)
	validated[ScenarioEngineScript.VALIDATED_SEQUENCE_MARKER] = true
	town_state.living_world.seeded_scenario_definitions_by_node[node_id.strip_edges()] = validated


func seeded_scenario_for_node(node_id: String) -> Dictionary:
	if town_state == null:
		return {}
	var lifecycle := environment_situation_cycle(node_id)
	var seeded := town_state.seeded_scenario_for_node(node_id)
	if lifecycle.is_empty():
		return seeded
	return seeded if str(seeded.get("id", "")) == str(lifecycle.get("scenario_id", "")) else {}


func seeded_scenario_definition_for_node(node_id: String) -> Dictionary:
	if town_state == null:
		return {}
	var lifecycle := environment_situation_cycle(node_id)
	var seeded := town_state.seeded_scenario_definition_for_node(node_id)
	if lifecycle.is_empty():
		return seeded
	return seeded if str(seeded.get("id", "")) == str(lifecycle.get("scenario_id", "")) else {}


func _seeded_scenario_definition_for_node_readonly(node_id: String) -> Dictionary:
	if town_state == null:
		return {}
	var lifecycle := environment_situation_cycle(node_id)
	var seeded := town_state._seeded_scenario_definition_for_node_readonly(node_id)
	if lifecycle.is_empty():
		return seeded
	return seeded if str(seeded.get("id", "")) == str(lifecycle.get("scenario_id", "")) else {}


func register_rumor_fact(fact_class: String, fact_id: String, payload: Dictionary) -> bool:
	return town_state != null and town_state.register_rumor_fact(fact_class, fact_id, payload)


func register_progressive_meter(meter_id: String, payload: Dictionary) -> Dictionary:
	return town_state.register_progressive_meter(meter_id, payload) if town_state != null else {}


func progressive_meter(meter_id: String) -> Dictionary:
	return town_state.progressive_meter(meter_id) if town_state != null else {}


func set_progressive_meter_value(meter_id: String, value: int) -> Dictionary:
	return town_state.set_progressive_meter_value(meter_id, value) if town_state != null else {}


func rumor_fact(fact_id: String) -> Dictionary:
	return town_state.rumor_fact(fact_id) if town_state != null else {}


func rumor_facts(fact_class: String = "") -> Array:
	return town_state.rumor_facts(fact_class) if town_state != null else []


func rumors_for_venue(node_id: String, speaker_side: String, count: int = 1, rng: RngStream = null, fact_class: String = "") -> Array:
	return town_state.rumors_for_venue(node_id, speaker_side, count, rng, fact_class) if town_state != null else []


func hear_rumor(rumor_id: String, retain_environment_rumor: bool = false) -> Dictionary:
	if town_state == null:
		return {}
	var heard: Dictionary = {}
	var delivered_rumor: Dictionary = {}
	for rumor_value in JsonCoerceScript._copy_array(current_environment.get("town_rumors", [])):
		if typeof(rumor_value) != TYPE_DICTIONARY:
			continue
		var rumor: Dictionary = rumor_value
		if str(rumor.get("id", "")) == rumor_id or str(rumor.get("fact_id", "")) == rumor_id:
			delivered_rumor = rumor.duplicate(true)
			heard = town_state.hear_rendered_rumor(rumor)
			break
	if heard.is_empty():
		heard = town_state.hear_rumor(rumor_id)
	if heard.is_empty():
		return {}
	var target_node_id := str(heard.get("target_node_id", "")).strip_edges()
	if not world_map.is_empty() and not target_node_id.is_empty():
		world_map = WorldMap.mark_heard(world_map, target_node_id, heard)
	var remaining: Array = []
	for rumor_value in JsonCoerceScript._copy_array(current_environment.get("town_rumors", [])):
		if typeof(rumor_value) == TYPE_DICTIONARY and str((rumor_value as Dictionary).get("id", "")) == str(heard.get("id", "")):
			continue
		remaining.append(rumor_value)
	if retain_environment_rumor and not delivered_rumor.is_empty():
		remaining.append(delivered_rumor)
	current_environment["town_rumors"] = remaining
	var fact := rumor_fact(str(heard.get("fact_id", "")))
	var payload := JsonCoerceScript._copy_dict(fact.get("payload", {}))
	if numbers_state != null and bool(payload.get("numbers_knowledge_fragment", false)):
		numbers_state.hear_staggered_close_rumor(str(heard.get("fact_id", "")))
	return heard


func heard_rumor_for_node(node_id: String) -> Dictionary:
	return town_state.heard_rumor_for_node(node_id) if town_state != null else {}


func traveler_node(character_id: String) -> String:
	return town_state.traveler_node(character_id) if town_state != null else ""


func travelers_at(node_id: String) -> Array:
	return town_state.travelers_at(node_id) if town_state != null else []


func traveler_state(character_id: String) -> Dictionary:
	return town_state.traveler_state(character_id) if town_state != null else {}


func record_reputation_incident(incident_type: String, node_id: String = "", magnitude: float = 1.0, context: Dictionary = {}) -> Dictionary:
	if town_state == null:
		return {}
	var source_node_id := node_id.strip_edges()
	if source_node_id.is_empty():
		source_node_id = current_world_node_id()
	return town_state.record_reputation_incident(incident_type, source_node_id, magnitude, context)


func local_reputation(node_id: String) -> Dictionary:
	return town_state.local_reputation(node_id) if town_state != null else {}


func record_reputation_from_result(result: Dictionary, deltas: Dictionary) -> void:
	if town_state == null or result.is_empty():
		return
	var node_id := current_world_node_id()
	if node_id.is_empty():
		return
	var source_id := str(result.get("source_id", "")).strip_edges().to_lower()
	var action_id := str(result.get("action_id", "")).strip_edges().to_lower()
	var action_kind := str(result.get("action_kind", "")).strip_edges().to_lower()
	var bankroll_delta := int(deltas.get("bankroll_delta", result.get("bankroll_delta", 0)))
	var suspicion_delta := int(deltas.get("suspicion_delta", result.get("suspicion_delta", 0)))
	var stake := maxi(0, int(result.get("stake", result.get("wager", 0))))
	if bankroll_delta >= maxi(40, stake * 3):
		record_reputation_incident("big_public_win", node_id, 1.0, {"source_id": source_id, "bankroll_delta": bankroll_delta})
	if action_id.begins_with("tip_") or action_id == "tip_dealer":
		record_reputation_incident("generous_tipper", node_id, 1.0, {"source_id": source_id, "bankroll_delta": bankroll_delta})
	var alarm_named := source_id.contains("alarm") or source_id.contains("security") or action_id.contains("alarm")
	if alarm_named or (action_kind in ["cheat", "risky"] and suspicion_delta >= 8):
		record_reputation_incident("alarm_tripped", node_id, 1.0, {"source_id": source_id, "suspicion_delta": suspicion_delta})


func scenario_weight_multiplier(archetype_id: String, scenario_id: String, tags: Array) -> float:
	if town_state == null:
		return CharacterChainModelScript.scenario_weight_multiplier(self, archetype_id, scenario_id)
	return town_state.scenario_weight_multiplier(archetype_id, scenario_id, tags) * CharacterChainModelScript.scenario_weight_multiplier(self, archetype_id, scenario_id)


func apply_town_generation_modifiers(environment_data: Dictionary, rng: RngStream = null) -> void:
	TownGeneration.apply_modifiers(self, environment_data, rng)


func apply_town_living_world_context(environment_data: Dictionary, rng: RngStream = null) -> void:
	if town_state == null or environment_data.is_empty():
		return
	TownGeneration.apply_traveler_generation_context(self, environment_data)
	TownGeneration.apply_reputation_generation_context(self, environment_data)
	TownGeneration.apply_sweep_generation_context(self, environment_data)
	TownGeneration.apply_rumor_generation_context(self, environment_data, rng)
	CharacterChainModelScript.apply_to_environment(self, environment_data)


func _unique_strings(values: Array) -> Array:
	var result: Array = []
	for value in JsonCoerceScript._string_array(values):
		if not result.has(value):
			result.append(value)
	return result


func travel_risk_decay(route_data: Dictionary) -> int:
	var base_decay := 0
	if route_data.has("risk_decay"):
		base_decay = clampi(int(route_data.get("risk_decay", 0)), 0, 100)
	else:
		var distance := str(route_data.get("distance", "near")).to_lower()
		base_decay = clampi(int(LOCAL_RISK_DECAY_BY_DISTANCE.get(distance, LOCAL_RISK_DECAY_BY_DISTANCE["near"])), 0, 100)
	var modifier := int(challenge_modifiers().get("local_risk_decay_percent_delta", 0))
	return clampi(base_decay + modifier, 0, 100)


func begin_travel_suspicion_decay(route_data: Dictionary, destination_archetype_id: String = "") -> Dictionary:
	return SecurityPressure.begin_travel_suspicion_decay(self, route_data, destination_archetype_id)


func finish_travel_suspicion_decay(travel_heat: Dictionary) -> Dictionary:
	return SecurityPressure.finish_travel_suspicion_decay(self, travel_heat)


static func _unavailable_hook(status: Dictionary, reason: String, availability_class: String = AVAILABILITY_CATEGORICAL_UNAVAILABLE) -> Dictionary:
	status["available"] = false
	status["disabled_reason"] = reason
	status["availability_class"] = availability_class
	return status


func service_hook_status(service_data: Dictionary, reserved_bankroll_credit: int = 0) -> Dictionary:
	var cost := maxi(0, int(round(float(service_data.get("cost", 0)) * challenge_service_cost_multiplier(service_data))))
	var status := {
		"available": true,
		"disabled_reason": "",
		"cost": cost,
		"availability_class": AVAILABILITY_AVAILABLE,
	}
	if service_data.is_empty():
		return _unavailable_hook(status, "Service is not available here.")
	if challenge_service_category_blocked(str(service_data.get("category", ""))):
		return _unavailable_hook(status, "This challenge blocks that service.")
	var availability := JsonCoerceScript._copy_dict(service_data.get("availability", {}))
	var single_use_flag := str(availability.get("single_use_flag", "")).strip_edges()
	if not single_use_flag.is_empty() and bool(narrative_flags.get(single_use_flag, false)):
		return _unavailable_hook(status, str(availability.get("blocked_text", "This one-time service is spent.")))
	var required_flags := JsonCoerceScript._copy_dict(availability.get("requires_flags", {}))
	for key in required_flags.keys():
		if narrative_flags.get(str(key), null) != required_flags[key]:
			return _unavailable_hook(status, str(availability.get("condition_text", "A service condition is not met.")))
	for flag_id in JsonCoerceScript._copy_array(availability.get("blocked_by_flags", [])):
		if bool(narrative_flags.get(str(flag_id), false)):
			return _unavailable_hook(status, str(availability.get("blocked_text", "This service is not available now.")))
	# Reserve the approved quote before advancing time.
	if cost > bankroll + maxi(0, reserved_bankroll_credit):
		return _unavailable_hook(status, "Not enough bankroll for this service.", AVAILABILITY_TRANSIENT_BLOCKED)
	var effect := JsonCoerceScript._copy_dict(service_data.get("effect", {}))
	if int(effect.get("alcohol_intake", 0)) > 0 and drunk_level + pending_drunk_absorption_amount() >= ALCOHOL_MAX:
		return _unavailable_hook(status, "Too drunk to make another drink help.", AVAILABILITY_TRANSIENT_BLOCKED)
	return status


func lender_hook_status(lender_data: Dictionary) -> Dictionary:
	return DebtLedger.lender_hook_status(self, lender_data)


func lender_repayment_status(lender_id: String) -> Dictionary:
	return DebtLedger.lender_repayment_status(self, lender_id)


func resolve_lender_favor(lender_id: String, resolution: String) -> Dictionary:
	return DebtLedger.resolve_lender_favor(self, lender_id, resolution)


func pawn_tickets_for_lender(lender_id: String) -> Array:
	return DebtLedger.pawn_tickets_for_lender(self, lender_id)


func add_sals_forfeited_item(item_id: String) -> void:
	var normalized_id := item_id.strip_edges()
	if normalized_id.is_empty():
		return
	sals_forfeited_item_ids.append(normalized_id)


func remove_sals_forfeited_item(item_id: String) -> void:
	var normalized_id := item_id.strip_edges()
	if normalized_id.is_empty():
		return
	for index in range(sals_forfeited_item_ids.size() - 1, -1, -1):
		if str(sals_forfeited_item_ids[index]) == normalized_id:
			sals_forfeited_item_ids.remove_at(index)
			return


func _crew_lender_repeat_status(current_location_id: String) -> Dictionary:
	return _crew_run_facade._crew_lender_repeat_status(current_location_id)


func economy_stake_ceiling(base_ceiling: int = -1) -> int:
	var available := bankroll if base_ceiling < 0 else mini(base_ceiling, bankroll)
	available = maxi(0, available)
	match economic_state:
		"insolvent":
			return 0
		"distressed":
			return mini(available, _fractional_bankroll_limit(4))
		"volatile":
			return mini(available, _fractional_bankroll_limit(2))
		_:
			return available


func wager_stake_ceiling(base_ceiling: int = -1) -> int:
	var liquid_balance := bankroll + grand_casino_chips if _is_grand_casino_environment(current_environment) else bankroll
	var available := liquid_balance if base_ceiling < 0 else mini(base_ceiling, liquid_balance)
	return maxi(0, available)


func economy_pressure_summary() -> String:
	match economic_state:
		"insolvent":
			return "Insolvent: no valid stake remains without help."
		"distressed":
			return "Distressed: large stakes can end the run."
		"volatile":
			return "Volatile: low cash makes big stakes dangerous."
		"growing":
			return "Growing: bankroll pressure is low."
		_:
			return "Stable: normal stake range."


func recovery_pressure_status(recovery_available: bool = false, bankroll_zero_deferred: bool = false) -> Dictionary:
	if run_status == RUN_STATUS_ENDED:
		if bool(narrative_flags.get("demo_victory", false)):
			return {
				"state": "victory",
				"title": "Victory",
				"summary": current_demo_victory_message(),
				"failed": false,
				"recovery_available": false,
				"terminal": true,
			}
		return {
			"state": "ended",
			"title": "Run ended",
			"summary": "This run is over.",
			"failed": false,
			"recovery_available": false,
			"terminal": true,
		}
	if run_status == RUN_STATUS_FAILED:
		var failure_summary := run_failure_message
		if failure_summary.strip_edges().is_empty():
			failure_summary = _failure_message_for_reason(run_failure_reason)
		return {
			"state": "failed",
			"title": _failure_title_for_reason(run_failure_reason),
			"summary": failure_summary,
			"failed": true,
			"recovery_available": false,
			"terminal": true,
			"reason": run_failure_reason,
		}
	var working_craps_wagers := has_working_craps_wagers()
	if not has_liquid_run_funds() and (bankroll_zero_deferred or working_craps_wagers):
		return {
			"state": "recovery",
			"title": "Wagers still on the table" if working_craps_wagers else "All-in result pending",
			"summary": "Your working craps wagers can still be resolved." if working_craps_wagers else "Your last wager is still resolving.",
			"failed": false,
			"recovery_available": true,
			"terminal": false,
		}
	if not has_liquid_run_funds():
		return {
			"state": "failed",
			"title": "Run failed",
			"summary": BANKROLL_ZERO_FAILURE_MESSAGE,
			"failed": true,
			"recovery_available": false,
			"terminal": true,
			"reason": FAILURE_BANKROLL_ZERO,
		}
	if economic_state == "distressed":
		return {
			"state": "distressed",
			"title": "Debt pressure",
			"summary": "Debt and low cash are squeezing your choices.",
			"failed": false,
			"recovery_available": true,
			"terminal": false,
		}
	if economic_state == "volatile":
		return {
			"state": "volatile",
			"title": "Low bankroll",
			"summary": "Cash is thin, so stakes are tighter.",
			"failed": false,
			"recovery_available": false,
			"terminal": false,
		}
	return {
		"state": economic_state,
		"title": economy_pressure_summary(),
		"summary": economy_pressure_summary(),
		"failed": false,
		"recovery_available": false,
		"terminal": false,
	}


func log_story(event_data: Dictionary) -> void:
	var story_entry := event_data.duplicate(true)
	story_log.append(story_entry)
	if str(story_entry.get("type", "")) == "event" and str(story_entry.get("event_id", "")) == "health_inspector" and str(story_entry.get("choice_id", "")) == "finish_one":
		var inspector_origin := str(story_entry.get("environment_id", "")).strip_edges()
		if not inspector_origin.is_empty():
			narrative_flags["health_inspector_origin_environment_id"] = inspector_origin
	_remember_story_seen_flags(story_entry)
	_compact_story_log()


func _compact_environment_history() -> void:
	var overflow := environment_history.size() - MAX_ENVIRONMENT_HISTORY_ENTRIES
	if overflow <= 0:
		return
	environment_history = environment_history.slice(overflow, environment_history.size())
	environment_history_archive_count = maxi(0, environment_history_archive_count) + overflow


func _compact_story_log() -> void:
	var overflow := story_log.size() - MAX_STORY_LOG_ENTRIES
	if overflow <= 0:
		return
	story_money_archive = RunMoneyFlowArchiveScript.append_evicted_rows(story_money_archive, story_log_archive_count, story_log.slice(0, overflow), _story_money_currency_rules())
	story_log = story_log.slice(overflow, story_log.size())
	story_log_archive_count = maxi(0, story_log_archive_count) + overflow


func _story_money_currency_rules() -> Dictionary:
	return {"chip_game_ids": GRAND_CASINO_CHIP_GAME_IDS, "grand_archetype_ids": GRAND_CASINO_ARCHETYPE_IDS}


func _remember_story_seen_flags(story_entry: Dictionary) -> void:
	var entry_type := str(story_entry.get("type", "")).strip_edges()
	if entry_type.is_empty():
		return
	narrative_flags["%s%s" % [STORY_SEEN_TYPE_FLAG_PREFIX, entry_type]] = true
	var event_id := str(story_entry.get("event_id", "")).strip_edges()
	if not event_id.is_empty():
		narrative_flags["%s%s:%s" % [STORY_SEEN_EVENT_FLAG_PREFIX, entry_type, event_id]] = true
	var objective_id := str(story_entry.get("objective_id", "")).strip_edges()
	if not objective_id.is_empty():
		narrative_flags["%s%s:%s" % [STORY_SEEN_OBJECTIVE_FLAG_PREFIX, entry_type, objective_id]] = true


func advance_environment_turns(amount: int = 1, profile_stages: bool = false) -> Dictionary:
	return TurnTransaction.advance_environment_turns(self, amount, profile_stages)


func advance_environment_turns_with_external_rollback(amount: int = 1) -> Dictionary:
	if current_environment.is_empty() or is_terminal():
		return {"ok": true, "applied": false, "errors": []}
	_owned_turn_publication_depth += 1
	var result := _advance_environment_turns_candidate(amount)
	_owned_turn_publication_depth -= 1
	if _owned_turn_publication_depth == 0 and _owned_turn_publication_pending:
		_owned_turn_publication_pending = false
		if bool(result.get("ok", false)):
			var proof := publish_room_presentation()
			if not bool(proof.get("ok", false)):
				return {"ok": false, "applied": false, "errors": proof.get("errors", []), "physical_membership_rejected": true}
	return result


func _advance_environment_turns_candidate(amount: int) -> Dictionary:
	return TurnTransaction.advance_environment_turns_candidate(self, amount)


func capture_runtime_rollback() -> Dictionary:
	return TurnTransaction.capture_runtime_rollback(self)


func restore_runtime_rollback(snapshot: Dictionary) -> void:
	TurnTransaction.restore_runtime_rollback(self, snapshot)


func detached_world_travel_candidate() -> RunState:
	var candidate := TurnTransaction.detached_environment_turn_candidate(self)
	var source_states: Variant = current_environment.get("game_states")
	if source_states is Dictionary:
		candidate.current_environment["game_states"] = (source_states as Dictionary).duplicate(true)
	candidate._room_event_membership_pending_context = _room_event_membership_pending_context.duplicate(true)
	candidate._inventory_presentation_revision = _inventory_presentation_revision
	return candidate


func publish_world_travel_candidate(candidate: RunState) -> void:
	_apply_environment_turn_snapshot(candidate._environment_turn_publish_snapshot(), true, true)
	_room_event_membership_pending_context = candidate._room_event_membership_pending_context
	_inventory_presentation_revision = candidate._inventory_presentation_revision
	for key in candidate._inactive_storage_projections:
		var prepared: RefCounted = candidate._inactive_storage_projections[key]
		var prior: RefCounted = _inactive_storage_projections.get(key)
		var retained := _inactive_storage_projection_bytes - (int(prior.retained_bytes) if prior != null else 0)
		if retained + int(prepared.retained_bytes) <= INACTIVE_STORAGE_PROJECTION_BUDGET:
			_inactive_storage_projections[key] = prepared
			_inactive_storage_projection_bytes = retained + int(prepared.retained_bytes)


func detached_host_action_candidate(mutable_game_state_key: String = "") -> RunState:
	return TurnTransaction.detached_host_action_candidate(self, mutable_game_state_key)


# Only the bound table can change during resolution.
func detached_host_resolution_candidate(mutable_game_state_key: String, shallow_machine_detach: bool = false) -> RunState:
	var candidate := TurnTransaction.shallow_turn_candidate(self)
	var environment := current_environment.duplicate(false)
	var source_states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var detached_states := source_states.duplicate(false)
	var state_key := mutable_game_state_key.strip_edges()
	if not state_key.is_empty() and typeof(source_states.get(state_key, null)) == TYPE_DICTIONARY:
		detached_states[state_key] = (source_states.get(state_key, {}) as Dictionary).duplicate(not shallow_machine_detach)
	environment["game_states"] = detached_states
	candidate.current_environment = environment
	candidate.town_state = town_state
	candidate.numbers_state = numbers_state
	return candidate


func detached_travel_preview_candidate() -> RunState:
	var candidate := TurnTransaction.shallow_turn_candidate(self)
	candidate.scenario_recent_by_archetype = scenario_recent_by_archetype.duplicate(false)
	candidate.environment_situation_cycles_by_node = environment_situation_cycles_by_node.duplicate(true)
	candidate.narrative_flags = narrative_flags.duplicate(false)
	candidate.story_flags = story_flags.duplicate(false)
	candidate.town_state = town_state.detached_travel_preview_candidate() if town_state != null else null
	candidate.numbers_state = numbers_state
	return candidate


func host_action_in_place_commit_safe() -> bool:
	return not current_environment.is_empty() \
		and not is_terminal() \
		and _turn_transaction_test_failure_stage.is_empty() \
		and not scenario_sequence_present()


func publish_host_action_candidate(candidate: RunState) -> bool:
	if candidate == null or candidate == self:
		return false
	TurnTransaction.publish_environment_turn_candidate(self, candidate)
	return true


func _environment_turn_publish_snapshot() -> Dictionary:
	return TurnTransaction.environment_turn_publish_snapshot(self)


func _environment_turn_snapshot() -> Dictionary:
	return TurnTransaction.environment_turn_snapshot(self)


func _apply_environment_turn_snapshot(snapshot: Dictionary, preserve_live_aliases: bool, replace_travel_roots: bool = false) -> void:
	TurnTransaction.apply_environment_turn_snapshot(self, snapshot, preserve_live_aliases, replace_travel_roots)


func _advance_global_boundary_start(safe_amount: int) -> void:
	if town_state != null:
		town_state.advance_actions(safe_amount)
	if delivery_has_active_run() and safe_amount > 0:
		active_delivery_run = DeliveryRunModelScript.advance_boundaries(
			active_delivery_run,
			safe_amount,
			current_world_node_id(),
			suspicion_level(),
			_crew_action_index(),
			str(current_environment.get("archetype_id", "")).strip_edges()
		)
		_apply_delivery_resolution()
	simulation_msec = maxi(0, simulation_msec + safe_amount * SIMULATION_ACTION_MSEC)
	event_cadence_advance_actions(safe_amount)
	if numbers_state != null:
		if current_world_node_id() == "small_underground_casino":
			ScenarioSession.ensure_scenario_host_public_context(self)
			numbers_state.host_mark_draw_presence(
				_numbers_host_capability,
				_crew_action_index(),
				current_world_node_id(),
				ScenarioSession.host_public_context(self),
			)
		NumbersDesk.apply_events(self, numbers_state.advance_to(_crew_action_index()))
	var alcohol_decay := safe_amount * DRUNK_TURN_DECAY
	if alcohol_decay > 0:
		change_drunk(-alcohol_decay)


func _advance_global_boundary_after_encounter(safe_amount: int) -> void:
	_advance_narrative_action_timers(safe_amount)


func _advance_global_boundary_before_local_cooldown(safe_amount: int) -> void:
	drunk_distortion_suppression_turns = maxi(0, drunk_distortion_suppression_turns - safe_amount)


func _advance_global_boundary_finish(safe_amount: int) -> bool:
	DebtLedger.advance_debt_clocks(self, safe_amount)
	_advance_crew_jobs()
	if safe_amount > 0:
		CrewPlayModelScript.advance_boundary(self, current_environment, _world1_host_capability)
		if not _crew_heist_boundary_sync():
			return false
	CharacterChainModelScript.advance(self, safe_amount)
	return true


func _advance_environment_layer_ambient(total_turns: int) -> void:
	var lines := JsonCoerceScript._string_array(JsonCoerceScript._copy_array(current_environment.get("layer_ambient_lines", [])))
	if lines.is_empty():
		return
	var interval := maxi(1, int(current_environment.get("layer_ambient_rotate_actions", 1)))
	var index := posmod(int(floor(float(maxi(0, total_turns)) / float(interval))), lines.size())
	current_environment["layer_ambient_index"] = index
	current_environment["layer_ambient_line"] = str(lines[index])


func _advance_crew_jobs() -> void:
	var action_index := _crew_action_index()
	var expiring_ids: Array = []
	for job_id_value in crew_jobs.keys():
		var job := _crew_job(str(job_id_value))
		if str(job.get("status", "")) == "resolved":
			continue
		var linked_delivery_job_pending := (
			not active_delivery_run.is_empty()
			and str(active_delivery_run.get("job_id", "")) == str(job_id_value)
			and (
				str(active_delivery_run.get("status", "")) == "active"
				or not bool(active_delivery_run.get("world_applied", false))
			)
		)
		if linked_delivery_job_pending:
			continue
		if action_index >= int(job.get("expires_at_action", action_index + 1)):
			expiring_ids.append(str(job_id_value))
	for job_id in expiring_ids:
		var job := _crew_job(str(job_id))
		if str(job.get("status", "")) == "offered":
			job["status"] = "accepted"
			job["accepted_action"] = action_index
			crew_jobs[str(job_id)] = job
		job = _crew_job(str(job_id))
		if str(job.get("status", "")) == "accepted":
			job["status"] = "active"
			job["active_action"] = action_index
			crew_jobs[str(job_id)] = job
		job_resolve(str(job_id), "abandoned", _crew_job_host_capability)


func start_heat_cooldown(actions: int, per_action: int = 1) -> void:
	var safe_actions := maxi(0, actions)
	var safe_per_action := maxi(0, per_action)
	if safe_actions <= 0 or safe_per_action <= 0:
		return
	narrative_flags[HEAT_COOLDOWN_ACTIONS_FLAG] = maxi(active_heat_cooldown_actions(), safe_actions)
	narrative_flags[HEAT_COOLDOWN_PER_ACTION_FLAG] = maxi(active_heat_cooldown_per_action(), safe_per_action)


func active_heat_cooldown_actions() -> int:
	return maxi(0, int(narrative_flags.get(HEAT_COOLDOWN_ACTIONS_FLAG, 0)))


func active_heat_cooldown_per_action() -> int:
	return maxi(0, int(narrative_flags.get(HEAT_COOLDOWN_PER_ACTION_FLAG, 0)))


func _advance_heat_cooldown(amount: int) -> void:
	var remaining_actions := active_heat_cooldown_actions()
	var per_action := active_heat_cooldown_per_action()
	if remaining_actions <= 0 or per_action <= 0:
		narrative_flags.erase(HEAT_COOLDOWN_ACTIONS_FLAG)
		narrative_flags.erase(HEAT_COOLDOWN_PER_ACTION_FLAG)
		return
	var consumed_actions := mini(remaining_actions, maxi(0, amount))
	if consumed_actions <= 0:
		return
	SecurityPressure.decrease_current_suspicion(self, consumed_actions * per_action)
	remaining_actions -= consumed_actions
	if remaining_actions > 0:
		narrative_flags[HEAT_COOLDOWN_ACTIONS_FLAG] = remaining_actions
	else:
		narrative_flags.erase(HEAT_COOLDOWN_ACTIONS_FLAG)
		narrative_flags.erase(HEAT_COOLDOWN_PER_ACTION_FLAG)


func _advance_travel_lock(amount: int) -> void:
	if amount <= 0 or current_environment.is_empty():
		return
	var remaining := maxi(0, int(current_environment.get("travel_lock_remaining", 0)))
	if remaining <= 0:
		return
	var next_remaining := maxi(0, remaining - amount)
	current_environment["travel_lock_remaining"] = next_remaining
	if next_remaining <= 0:
		current_environment.erase("travel_lock_source")


func resolve_current_police_sweep_encounter() -> Dictionary:
	return PoliceEncounter.check_police_sweep_boundary(self)


func _advance_narrative_action_timers(amount: int) -> void:
	if amount <= 0:
		return
	for key in ["shift_change_rookie_actions", "lights_out_unwatched_actions"]:
		if narrative_flags.has(key):
			narrative_flags[key] = maxi(0, int(narrative_flags.get(key, 0)) - amount)


func _crew_job(job_id: String) -> Dictionary:
	return _crew_run_facade._crew_job(job_id)


func _crew_action_index() -> int:
	return _crew_run_facade._crew_action_index()


func _debt_index(debt_id: String) -> int:
	var target_id := debt_id.strip_edges()
	if target_id.is_empty():
		return -1
	for index in range(debt.size()):
		if typeof(debt[index]) != TYPE_DICTIONARY:
			continue
		var debt_data := debt[index] as Dictionary
		if str(debt_data.get("id", "")) == target_id:
			return index
	return -1


func resolve_event(event_id: String, profile_stages: bool = false, next_archetype_additions: Array = []) -> Dictionary:
	if current_environment.is_empty() or event_id.is_empty():
		return {}
	var resolved: Array = current_environment.get("resolved_event_ids", [])
	if not resolved.has(event_id):
		resolved.append(event_id)
	current_environment["resolved_event_ids"] = resolved
	if is_layered_environment():
		var layer_states := JsonCoerceScript._copy_dict(current_environment.get("layer_states", {}))
		for layer_id_value in layer_states.keys():
			var layer_state := JsonCoerceScript._copy_dict(layer_states.get(layer_id_value, {}))
			var layer_resolved := JsonCoerceScript._copy_array(layer_state.get("resolved_event_ids", []))
			if not layer_resolved.has(event_id):
				layer_resolved.append(event_id)
			layer_state["resolved_event_ids"] = layer_resolved
			layer_states[layer_id_value] = layer_state
		current_environment["layer_states"] = layer_states
	return prepare_resolved_event_membership_for_publication(event_id, profile_stages, next_archetype_additions)


func set_story_flag(flag_id: String, value: Variant = true) -> void:
	var clean_id := flag_id.strip_edges()
	if clean_id.is_empty():
		return
	story_flags[clean_id] = value
	narrative_flags[clean_id] = value


func enqueue_triggered_event(event_id: String, source: String = "", context: Dictionary = {}, entry_overrides: Dictionary = {}, event_environment: Variant = null) -> bool:
	var normalized_id := event_id.strip_edges()
	if normalized_id == "crew_favor_delivery" and not crew_package_solicitation_available(): return false
	if normalized_id.is_empty():
		return false
	if is_terminal() and str(entry_overrides.get("presentation", "modal")) == "talk":
		return false
	if str(active_triggered_event.get("event_id", "")) == normalized_id:
		return false
	for entry_value in pending_triggered_events:
		if typeof(entry_value) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = entry_value
		if str(entry.get("event_id", "")) == normalized_id:
			return false
	if pending_triggered_events.size() >= MAX_PENDING_TRIGGERED_EVENTS:
		return false
	var manual_talk := source == "event_object" or str(context.get("source", "")) == "event_object"
	if str(entry_overrides.get("presentation", "modal")) == "talk" and not manual_talk:
		if neutral_talk_dismissed_at_current_boundary(normalized_id):
			return false
	if normalized_id == "crew_favor_delivery" and not _crew_package_hourly_attempt(): return false
	var entry := {
		"event_id": normalized_id,
		"source": source,
		"context": context,
		"environment_id": str(current_environment.get("id", "")),
		"environment_turns": int(current_environment.get("turns", 0)),
	}
	for key in entry_overrides.keys():
		entry[str(key)] = entry_overrides[key]
	if normalized_id == "crew_favor_delivery":
		narrative_flags["crew_package_next_offer_clock"] = game_clock_minutes + CREW_PACKAGE_OFFER_COOLDOWN_MINUTES
	var queued := SaveNormalization.normalize_triggered_event_entry(entry)
	# Snapshot the room once, after admission.
	if event_environment is Dictionary:
		queued["context"]["environment_snapshot"] = environment_context_snapshot(event_environment)
	pending_triggered_events.append(queued)
	return true


func enqueue_dialogue(dialogue_id: String, event_id: String, speaker: Dictionary, current_node: String, source: String = "dialogue", context: Dictionary = {}) -> bool:
	var clean_dialogue_id := dialogue_id.strip_edges()
	var clean_event_id := event_id.strip_edges()
	if clean_dialogue_id.is_empty():
		return false
	if clean_event_id.is_empty():
		clean_event_id = "dialogue:%s" % clean_dialogue_id
	var node_id := current_node.strip_edges()
	var overrides := {
		"presentation": "talk",
		"dialogue_id": clean_dialogue_id,
		"current_node": node_id,
		"speaker": speaker.duplicate(true),
	}
	return enqueue_triggered_event(clean_event_id, source, context, overrides)


func update_pending_talk_dialogue_node(event_id: String, node_id: String) -> bool:
	var expected_id := event_id.strip_edges()
	var clean_node := node_id.strip_edges()
	if expected_id.is_empty() or clean_node.is_empty():
		return false
	for index in range(pending_triggered_events.size()):
		var entry := SaveNormalization.normalize_triggered_event_entry(pending_triggered_events[index])
		if str(entry.get("presentation", "modal")) != "talk":
			continue
		if str(entry.get("event_id", "")) != expected_id:
			continue
		if str(entry.get("dialogue_id", "")).strip_edges().is_empty():
			return false
		entry["current_node"] = clean_node
		pending_triggered_events[index] = entry
		return true
	return false


func next_pending_triggered_event() -> Dictionary:
	return next_pending_modal_triggered_event()


func next_pending_modal_triggered_event() -> Dictionary:
	if pending_triggered_events.is_empty():
		return {}
	for entry_value in pending_triggered_events:
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value)
		if entry.is_empty() or str(entry.get("presentation", "modal")) == "talk":
			continue
		return entry
	return {}


func next_pending_talk_event() -> Dictionary:
	var entry := _next_pending_talk_event()
	if not entry.is_empty():
		entry["context"] = JsonCoerceScript._copy_dict(entry.get("context", {}))
	return entry


func focused_talk_speaker() -> Dictionary:
	# Normalization owns the speaker. Leave the room snapshot in the queue.
	return _next_pending_talk_event().get("speaker", {})


func focused_talk_event_expires() -> bool:
	var entry := _next_pending_talk_event()
	return bool(entry.get("timing", {}).get("expires", false))


func _next_pending_talk_event() -> Dictionary:
	if is_tutorial_run():
		for entry_value in pending_triggered_events:
			var intervention_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			var intervention_context: Dictionary = intervention_entry.get("context", {}) if typeof(intervention_entry.get("context", {})) == TYPE_DICTIONARY else {}
			var intervention_source := str(intervention_entry.get("source", intervention_context.get("source", "")))
			if str(intervention_entry.get("presentation", "modal")) == "talk" and intervention_source == "tutorial_intervention":
				return intervention_entry
		var family_loan_entry: Dictionary = {}
		var family_debt_guide_pending := false
		for entry_value in pending_triggered_events:
			var ordered_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			if str(ordered_entry.get("presentation", "modal")) != "talk":
				continue
			var ordered_event_id := str(ordered_entry.get("event_id", ""))
			if ordered_event_id == "family_loan":
				family_loan_entry = ordered_entry
			elif ordered_event_id == "tutorial_guide:tutorial_family_debt":
				family_debt_guide_pending = true
		if not family_loan_entry.is_empty() and family_debt_guide_pending:
			return family_loan_entry
		for entry_value in pending_triggered_events:
			var tutorial_entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
			var tutorial_context: Dictionary = tutorial_entry.get("context", {}) if typeof(tutorial_entry.get("context", {})) == TYPE_DICTIONARY else {}
			var is_guide_entry := str(tutorial_entry.get("source", "")) == "tutorial_guide" \
				or str(tutorial_context.get("source", "")) == "tutorial_guide" \
				or not str(tutorial_context.get("tutorial_lesson_id", "")).strip_edges().is_empty()
			if str(tutorial_entry.get("presentation", "modal")) == "talk" and is_guide_entry:
				return tutorial_entry
	for entry_value in pending_triggered_events:
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
		if str(entry.get("event_id", "")) == "crew_favor_delivery" and (delivery_has_active_run() or not crew_package_scene_allows_offer()): continue
		if str(entry.get("presentation", "modal")) == "talk":
			return entry
	return {}


func pending_talk_event_count() -> int:
	var count := 0
	for entry_value in pending_triggered_events:
		if _is_pending_triggered_talk(entry_value):
			count += 1
	return count


func pending_talk_event(event_id: String) -> Dictionary:
	var target_id := event_id.strip_edges()
	if target_id.is_empty():
		return {}
	for entry_value in pending_triggered_events:
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value)
		if str(entry.get("presentation", "modal")) == "talk" and str(entry.get("event_id", "")) == target_id:
			return entry
	return {}


func complete_talk_event_resolution(event_id: String = "") -> void:
	var expected_id := event_id.strip_edges()
	for index in range(pending_triggered_events.size()):
		var entry := SaveNormalization.normalize_triggered_event_entry(pending_triggered_events[index])
		if str(entry.get("presentation", "modal")) != "talk":
			continue
		if expected_id.is_empty() or str(entry.get("event_id", "")) == expected_id:
			pending_triggered_events.remove_at(index)
			return


func _neutral_dialogue_dismissal_context(event_id: String) -> Dictionary:
	return {
		"environment_id": str(current_environment.get("id", "")),
		"action_index": int(event_cadence.get("action_index", 0)),
		"crew_hour": int(game_clock_minutes / 60) if event_id == "crew_favor_delivery" else -1,
	}


func neutral_talk_dismissed_at_current_boundary(event_id: String) -> bool:
	var dismissed := JsonCoerceScript._copy_dict(narrative_flags.get("neutral_dialogue_dismissals", {}))
	var prior := JsonCoerceScript._copy_dict(dismissed.get(event_id, {}))
	var current := _neutral_dialogue_dismissal_context(event_id)
	return not prior.is_empty() and str(prior.get("environment_id", "")) == str(current.environment_id) \
			and int(prior.get("action_index", -1)) == int(current.action_index) \
			and int(prior.get("crew_hour", -2)) == int(current.crew_hour)


func dismiss_talk_event_without_effect(event_id: String) -> bool:
	var entry := pending_talk_event(event_id)
	if entry.is_empty():
		return false
	var dismissed := JsonCoerceScript._copy_dict(narrative_flags.get("neutral_dialogue_dismissals", {}))
	dismissed[event_id] = _neutral_dialogue_dismissal_context(event_id)
	narrative_flags["neutral_dialogue_dismissals"] = dismissed
	complete_talk_event_resolution(event_id)
	return true


func retire_pending_talk_events() -> int:
	var retired_count := 0
	for index in range(pending_triggered_events.size() - 1, -1, -1):
		var entry := SaveNormalization.normalize_triggered_event_entry(pending_triggered_events[index])
		if str(entry.get("presentation", "modal")) != "talk":
			continue
		pending_triggered_events.remove_at(index)
		retired_count += 1
	return retired_count


func advance_focused_talk_event_actions(amount: int = 1) -> Dictionary:
	var step_count := maxi(0, amount)
	if step_count <= 0:
		return {}
	for index in range(pending_triggered_events.size()):
		var entry_value: Variant = pending_triggered_events[index]
		if not _is_pending_triggered_talk(entry_value):
			continue
		# The queue owns the context. Copy only on expiry.
		var entry := SaveNormalization.normalize_triggered_event_entry(entry_value, false)
		var timing: Dictionary = entry.get("timing", {})
		if not bool(timing.get("expires", false)):
			return {}
		var remaining := maxi(0, int(timing.get("remaining_actions", timing.get("duration_actions", 0))))
		if remaining <= 0:
			pending_triggered_events[index] = entry
			return entry.duplicate(true)
		remaining = maxi(0, remaining - step_count)
		timing["remaining_actions"] = remaining
		entry["timing"] = timing
		pending_triggered_events[index] = entry
		if remaining <= 0:
			return entry.duplicate(true)
		return {}
	return {}


func begin_triggered_event_resolution(entry: Dictionary) -> Dictionary:
	var normalized := SaveNormalization.normalize_triggered_event_entry(entry)
	if normalized.is_empty():
		return {}
	if not pending_triggered_events.is_empty():
		for index in range(pending_triggered_events.size()):
			var pending := SaveNormalization.normalize_triggered_event_entry(pending_triggered_events[index])
			if str(pending.get("event_id", "")) == str(normalized.get("event_id", "")):
				pending_triggered_events.remove_at(index)
				break
	normalized["active"] = true
	active_triggered_event = normalized
	return active_triggered_event.duplicate(true)


func complete_triggered_event_resolution(event_id: String = "") -> void:
	if active_triggered_event.is_empty():
		return
	var expected_id := event_id.strip_edges()
	if not expected_id.is_empty() and str(active_triggered_event.get("event_id", "")) != expected_id:
		return
	active_triggered_event = {}


func add_pending_bag_marker(marker: Dictionary) -> Dictionary:
	var normalized := _normalize_pending_bag_marker(marker)
	if normalized.is_empty():
		return {}
	var marker_id := str(normalized.get("marker_id", "")).strip_edges()
	if not marker_id.is_empty():
		for existing_value in pending_bags:
			var existing := _normalize_pending_bag_marker(existing_value)
			if str(existing.get("marker_id", "")) == marker_id:
				return existing
	if pending_bags.size() >= MAX_PENDING_BAG_MARKERS:
		return {}
	pending_bags.append(normalized)
	return normalized.duplicate(true)


func pending_bag_markers() -> Array:
	pending_bags = SaveNormalization.normalize_pending_bag_markers(pending_bags)
	return pending_bags.duplicate(true)


func clear_pending_bag_markers() -> void:
	pending_bags = []


func add_next_archetypes(archetype_ids: Array) -> void:
	if current_environment.is_empty():
		return
	var clean_ids := JsonCoerceScript._string_array(archetype_ids)
	var next_ids: Array = current_environment.get("next_archetypes", [])
	for id in clean_ids:
		if not id.is_empty() and not next_ids.has(id):
			next_ids.append(id)
	current_environment["next_archetypes"] = next_ids
	unlocked_travel = _unique_strings(unlocked_travel + clean_ids)
	if has_world_map():
		world_map = WorldMap.unlock_runtime_nodes(world_map, clean_ids, WorldMap.DISCOVERY_SOURCE_EVENT, true)


func set_next_archetypes(archetype_ids: Array) -> void:
	if current_environment.is_empty():
		return
	var clean_ids := JsonCoerceScript._string_array(archetype_ids)
	current_environment["next_archetypes"] = clean_ids
	unlocked_travel = _unique_strings(unlocked_travel + clean_ids)
	if has_world_map():
		world_map = WorldMap.unlock_runtime_nodes(world_map, clean_ids, WorldMap.DISCOVERY_SOURCE_EVENT, true)


func is_terminal() -> bool:
	return run_status == RUN_STATUS_FAILED or run_status == RUN_STATUS_ENDED


func record_score_spending(amount: int, _source_type: String = "") -> void:
	var spend := maxi(0, amount)
	if spend <= 0:
		return
	run_spending_score = maxi(0, run_spending_score + spend)


func record_score_spending_from_result(result: Dictionary, deltas: Dictionary) -> void:
	var result_type := str(result.get("type", ""))
	var action_id := str(result.get("action_id", ""))
	var action_kind := str(result.get("action_kind", ""))
	if result_type == "travel" or action_kind == "travel":
		var travel_spend := maxi(0, -int(deltas.get("bankroll_delta", result.get("bankroll_delta", 0))))
		record_score_spending(travel_spend, "travel")
		return
	if action_id == "buy_item" or result_type == "item_purchase" or _result_story_has_type(deltas, "item_purchase"):
		var item_spend := maxi(0, int(result.get("price", 0)))
		if item_spend <= 0:
			item_spend = _first_story_price(deltas, "item_purchase")
		if item_spend <= 0:
			item_spend = maxi(0, -int(deltas.get("bankroll_delta", result.get("bankroll_delta", 0))))
		record_score_spending(item_spend, "items")


func terminal_score_multiplier() -> int:
	return TERMINAL_SCORE_VICTORY_MULTIPLIER if run_status == RUN_STATUS_ENDED else 1


func terminal_score() -> int:
	return (run_spending_score + maxi(0, int(narrative_flags.get("grand_casino_uncashed_chip_score_value", 0)))) * terminal_score_multiplier()


func terminal_score_summary() -> Dictionary:
	var multiplier := terminal_score_multiplier()
	var uncashed_chip_value := maxi(0, int(narrative_flags.get("grand_casino_uncashed_chip_score_value", 0)))
	var base_score := run_spending_score + uncashed_chip_value
	return {
		"base_spending": base_score,
		"run_spending": run_spending_score,
		"uncashed_chip_score_value": uncashed_chip_value,
		"uncashed_chip_amount": maxi(0, int(narrative_flags.get("grand_casino_uncashed_chip_amount", 0))),
		"multiplier": multiplier,
		"score": base_score * multiplier,
	}


func seed_is_hidden() -> bool:
	if bool(challenge_config.get("hidden_seed", false)):
		return true
	var modifiers := JsonCoerceScript._copy_dict(challenge_config.get("modifiers", {}))
	return bool(modifiers.get("hidden_seed", false))


func player_facing_seed_text() -> String:
	return "Hidden daily challenge" if seed_is_hidden() else seed_text


func _result_story_has_type(deltas: Dictionary, story_type: String) -> bool:
	for story_value in JsonCoerceScript._copy_array(deltas.get("story_log", [])):
		if typeof(story_value) == TYPE_DICTIONARY and str((story_value as Dictionary).get("type", "")) == story_type:
			return true
	return false


func _first_story_price(deltas: Dictionary, story_type: String) -> int:
	for story_value in JsonCoerceScript._copy_array(deltas.get("story_log", [])):
		if typeof(story_value) != TYPE_DICTIONARY:
			continue
		var story_entry := story_value as Dictionary
		if str(story_entry.get("type", "")) == story_type:
			return maxi(0, int(story_entry.get("price", 0)))
	return 0


func fail_run(reason: String, message: String = "") -> void:
	if run_status == RUN_STATUS_ENDED and bool(narrative_flags.get("demo_victory", false)):
		return
	run_status = RUN_STATUS_FAILED
	run_failure_reason = reason if not reason.strip_edges().is_empty() else FAILURE_BANKROLL_ZERO
	run_failure_message = message if not message.strip_edges().is_empty() else _failure_message_for_reason(run_failure_reason)
	if run_failure_reason == FAILURE_CASINO_TAKEN_OUT_BACK:
		record_reputation_incident("thrown_out", current_world_node_id(), 1.0, {"reason": run_failure_reason})
	retire_pending_talk_events()
	if bankroll <= 0:
		bankroll = 0
		economic_state = "insolvent"


func evaluate_immediate_terminal_state(defer_bankroll_zero: bool = false) -> Dictionary:
	_evaluate_immediate_terminal_state(defer_bankroll_zero)
	return recovery_pressure_status(false, defer_bankroll_zero)


func current_suspicion_location_id() -> String:
	return SecurityPressure.suspicion_location_id_for_environment(self, current_environment)


func _activate_current_local_suspicion(preserve_active_level: bool) -> void:
	SecurityPressure.activate_current_local_suspicion(self, preserve_active_level)


static func normalize_heat_history(entries: Array) -> Array:
	return SecurityPressure.normalize_heat_history(entries)


static func downsample_heat_history(entries: Array, target_size: int = HEAT_HISTORY_COMPACT_TARGET) -> Array:
	return SecurityPressure.downsample_heat_history(entries, target_size)


func _story_log_has_demo_victory(objective_id: String) -> bool:
	var normalized_objective := objective_id.strip_edges()
	if normalized_objective.is_empty() and bool(narrative_flags.get("%sdemo_victory" % STORY_SEEN_TYPE_FLAG_PREFIX, false)):
		return true
	if not normalized_objective.is_empty() and bool(narrative_flags.get("%sdemo_victory:%s" % [STORY_SEEN_OBJECTIVE_FLAG_PREFIX, normalized_objective], false)):
		return true
	for entry in story_log:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var story_entry := entry as Dictionary
		if str(story_entry.get("type", "")) != "demo_victory":
			continue
		if normalized_objective.is_empty() or str(story_entry.get("objective_id", "")) == normalized_objective:
			return true
	return false


func _story_log_has_type(entry_type: String, event_id: String = "") -> bool:
	var normalized_type := entry_type.strip_edges()
	var normalized_event := event_id.strip_edges()
	if normalized_type.is_empty():
		return false
	if normalized_event.is_empty() and bool(narrative_flags.get("%s%s" % [STORY_SEEN_TYPE_FLAG_PREFIX, normalized_type], false)):
		return true
	if not normalized_event.is_empty() and bool(narrative_flags.get("%s%s:%s" % [STORY_SEEN_EVENT_FLAG_PREFIX, normalized_type, normalized_event], false)):
		return true
	for entry in story_log:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var story_entry := entry as Dictionary
		if str(story_entry.get("type", "")) != normalized_type:
			continue
		if normalized_event.is_empty() or str(story_entry.get("event_id", "")) == normalized_event:
			return true
	return false


func _evaluate_immediate_terminal_state(defer_bankroll_zero: bool = false) -> void:
	if run_status == RUN_STATUS_ENDED:
		return
	if run_status == RUN_STATUS_FAILED:
		return
	if _crew_heist_capture_whale_attention():
		return
	var heat_rerouted := handle_grand_casino_heat_reroute("immediate_terminal")
	if suspicion_level() >= 100:
		if heat_rerouted:
			return
		fail_run(FAILURE_POLICE_CAPTURE, POLICE_CAPTURE_FAILURE_MESSAGE)
		return
	if not has_liquid_run_funds() and not defer_bankroll_zero and not closing_time_forced_travel_required() and not has_pending_paid_game_resolution():
		fail_run(FAILURE_BANKROLL_ZERO, BANKROLL_ZERO_FAILURE_MESSAGE)


func _failure_title_for_reason(reason: String) -> String:
	match reason:
		FAILURE_CASINO_TAKEN_OUT_BACK:
			return "Taken out back"
		FAILURE_ABANDONED:
			return "Run abandoned"
		FAILURE_POLICE_CAPTURE:
			return "Captured by police"
		FAILURE_STRANDED:
			return "Run stranded"
		FAILURE_BANKROLL_ZERO:
			return "Run failed"
		_:
			return "Run failed"


func _failure_message_for_reason(reason: String) -> String:
	match reason:
		FAILURE_CASINO_TAKEN_OUT_BACK:
			return CASINO_TAKEN_OUT_BACK_FAILURE_MESSAGE
		FAILURE_ABANDONED:
			return ABANDONED_FAILURE_MESSAGE
		FAILURE_POLICE_CAPTURE:
			return POLICE_CAPTURE_FAILURE_MESSAGE
		FAILURE_STRANDED:
			return STRANDED_FAILURE_MESSAGE
		FAILURE_BANKROLL_ZERO:
			return BANKROLL_ZERO_FAILURE_MESSAGE
		_:
			return "The run is over."


func to_dict() -> Dictionary:
	return RunStateSchemaScript.serialize(self)


func _run_state_schema_values() -> Dictionary:
	return RunPersistence.schema_values(self)


func world_sequence_preview_delivery_outcome(token: String, outcome: String = "delivered") -> Dictionary:
	var registration := JsonCoerceScript._copy_dict(world_sequence_registrations.get(token, {}))
	if registration.is_empty(): return {"ok": false, "errors": ["world sequence delivery registration is missing"]}
	return CrewWorldSequenceAdapterScript.preview_outcome(current_environment, token, WorldSequences.definition(self, token), outcome, WorldSequences.delivery_owner_cause(self, token, outcome))


func world_sequence_commit_delivery_outcome(token: String, node_id: String = "") -> Dictionary:
	var checkpointed := world_sequence_checkpoint_delivery_outcome(token, node_id)
	if not bool(checkpointed.get("ok", false)): return checkpointed
	var materialized := world_sequence_materialize_delivery_checkpoint(token)
	if not bool(materialized.get("ok", false)): return materialized
	return checkpointed


func world_sequence_checkpoint_delivery_outcome(token: String, node_id: String = "") -> Dictionary:
	return WorldSequences.checkpoint_delivery_outcome(self, token, node_id)


func world_sequence_materialize_delivery_checkpoint(token: String) -> Dictionary:
	return WorldSequences.materialize_delivery_checkpoint(self, token)


func world_sequence_resume_delivery_checkpoint() -> Dictionary:
	return WorldSequences.resume_delivery_checkpoint(self)


func to_save_snapshot(deep_copy_seeded_scenario_definitions: bool = true) -> Dictionary:
	return RunPersistence.snapshot(self, deep_copy_seeded_scenario_definitions, false)


func to_action_snapshot_without_world(use_live_room: bool = false) -> Dictionary:
	return RunPersistence.snapshot(self, false, false, false, false, use_live_room)


func to_save_snapshot_for_encoding() -> Dictionary:
	return RunPersistence.snapshot(self, false, false, true)


func capture_autosave_projection() -> Dictionary:
	# Resolve authored maps before starting the save worker.
	var snapshot := _detach_save_snapshot(RunPersistence.snapshot(self, false, false, true, true, true, true))
	var rooms: Array[Dictionary] = []
	RunPersistence.queue_autosave_room(rooms, snapshot, "current_environment", true)
	for node: Variant in snapshot.get("world_map", {}).get("nodes", []):
		if node is Dictionary:
			RunPersistence.queue_autosave_room(rooms, node, "environment", false)
	var casino_rooms: Dictionary = snapshot["grand_casino_room_states"]
	for room_id in casino_rooms:
		RunPersistence.queue_autosave_room(rooms, casino_rooms, room_id, false)
	return {"snapshot": snapshot, "rooms": rooms, "room_index": 0}


static func advance_autosave_projection(job: Dictionary, budget_usec: int = 0) -> bool:
	var started := Time.get_ticks_usec()
	var rooms: Array[Dictionary] = job["rooms"]
	while int(job["room_index"]) < rooms.size():
		var room := rooms[int(job["room_index"])]
		var owner: Dictionary = room["owner"]
		var key: Variant = room["key"]
		owner[key] = _environment_for_persistent_storage(owner[key], false, room["active"], room["authority"])
		job["room_index"] += 1
		if budget_usec > 0 and Time.get_ticks_usec() - started >= budget_usec:
			break
	return int(job["room_index"]) >= rooms.size()


func _detach_save_snapshot(snapshot: Dictionary) -> Dictionary:
	var town: Dictionary = snapshot["town_state"]
	var living_world: Dictionary = town.get("living_world", {})
	const DEFINITIONS := "seeded_scenario_definitions_by_node"
	var definitions: Variant = living_world.get(DEFINITIONS)
	living_world.erase(DEFINITIONS)
	var detached := snapshot.duplicate(true)
	if definitions != null:
		detached["town_state"]["living_world"][DEFINITIONS] = definitions
	return detached


func to_travel_preview_snapshot() -> Dictionary:
	return RunPersistence.snapshot(self, false, true)


func from_dict(data: Dictionary) -> void:
	_room_event_membership_pending_context = {}
	RunStateSchemaScript.restore(self, data)
	RunPersistence.restore_missing_comped_suite_credit(self)
	RoomStorage.prime_inactive_storage_projections(self)


func restore_save_in_steps(data: Dictionary, frame_boundary: Signal) -> void:
	_room_event_membership_pending_context = {}
	await RunStateSchemaScript.restore_in_steps(self, data, frame_boundary)
	RunPersistence.restore_missing_comped_suite_credit(self)
	await frame_boundary
	await RoomStorage.prime_projections_in_steps(self, [], frame_boundary)
	_grand_casino_room_states_for_save(false, true)


func comped_suite_offer_grant_flags() -> Dictionary:
	return {
		"grand_casino_comp_suite_rests": maxi(0, int(narrative_flags.get("grand_casino_comp_suite_rests", 0))) + 1,
		"grand_casino_comp_suite_offer_grants": maxi(0, int(narrative_flags.get("grand_casino_comp_suite_offer_grants", 0))) + 1,
	}


func _run_state_schema_restore(data: Dictionary, frame_boundary: Signal = Signal()) -> void:
	await RunPersistence.restore_schema(self, data, frame_boundary)


static func text_to_seed(text: String) -> int:
	var hash_value := 2166136261
	for index in range(text.length()):
		hash_value = hash_value ^ text.unicode_at(index)
		hash_value = (hash_value * 16777619) & 0x7fffffff
	return max(1, hash_value)


static func standard_challenge(p_seed_text: String = "FOUNDATION-SEED") -> Dictionary:
	var resolved_seed := p_seed_text if not p_seed_text.is_empty() else "FOUNDATION-SEED"
	return _challenge_config("standard", "standard", resolved_seed)


static func daily_challenge(daily_id: String, p_seed_text: String = "", hidden_seed: bool = false) -> Dictionary:
	var resolved_daily_id := daily_id if not daily_id.is_empty() else "UNSET-DAILY"
	var resolved_seed := p_seed_text if not p_seed_text.is_empty() else "DAILY:%s" % resolved_daily_id
	var config := _challenge_config(
		"daily",
		"daily",
		resolved_seed,
		resolved_daily_id,
		{"leaderboard_scope": "daily"}
	)
	if hidden_seed:
		config["hidden_seed"] = true
	return config


static func custom_challenge(challenge_id: String, p_seed_text: String, modifiers: Dictionary = {}) -> Dictionary:
	var resolved_id := challenge_id if not challenge_id.is_empty() else "custom"
	var resolved_seed := p_seed_text if not p_seed_text.is_empty() else resolved_id
	return _challenge_config("custom", resolved_id, resolved_seed, "", modifiers)


static func _challenge_config(mode: String, challenge_id: String, p_seed_text: String, daily_id: String = "", modifiers: Dictionary = {}) -> Dictionary:
	return {
		"mode": mode,
		"id": challenge_id,
		"seed_text": p_seed_text,
		"daily_id": daily_id,
		"modifiers": modifiers.duplicate(true),
		"hidden_seed": false,
	}


static func normalize_challenge(p_seed_text: String, config: Dictionary = {}) -> Dictionary:
	if config.is_empty():
		return standard_challenge(p_seed_text)

	var normalized: Dictionary = config.duplicate(true)
	normalized["mode"] = normalized.get("mode", "custom")
	normalized["id"] = normalized.get("id", normalized.get("mode", "custom"))
	normalized["seed_text"] = normalized.get("seed_text", p_seed_text if not p_seed_text.is_empty() else "FOUNDATION-SEED")
	normalized["daily_id"] = normalized.get("daily_id", "")
	normalized["modifiers"] = JsonCoerceScript._copy_dict(normalized.get("modifiers", {}))
	normalized["hidden_seed"] = bool(normalized.get("hidden_seed", false))
	if normalized.has("tutorial"):
		normalized["tutorial"] = bool(normalized.get("tutorial", false))
	if normalized.has("exclude_profile_stats"):
		normalized["exclude_profile_stats"] = bool(normalized.get("exclude_profile_stats", false))
	return normalized


static func challenge_key(config: Dictionary) -> String:
	return "%s|%s|%s|%s" % [
		config.get("mode", "standard"),
		config.get("id", "standard"),
		config.get("seed_text", "FOUNDATION-SEED"),
		_mods_text(config.get("modifiers", {})),
	]


static func _mods_text(modifiers: Dictionary) -> String:
	var keys: Array = modifiers.keys()
	keys.sort()
	var parts: Array = []
	for key in keys:
		parts.append("%s=%s" % [key, modifiers[key]])
	return ";".join(parts)


func _item_effect_index() -> Dictionary:
	if _item_effects_loaded:
		return _item_effects_by_id
	_item_effects_loaded = true
	_item_effects_by_id = {}
	if not FileAccess.file_exists(ITEM_DEFINITIONS_PATH):
		return _item_effects_by_id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEM_DEFINITIONS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		return _item_effects_by_id
	for item_value in parsed as Array:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		var effect := JsonCoerceScript._copy_dict(item.get("effect", {}))
		if not effect.is_empty():
			_item_effects_by_id[item_id] = effect
	return _item_effects_by_id


func _item_definition_index() -> Dictionary:
	if _item_definitions_loaded:
		return _item_definitions_by_id
	_item_definitions_loaded = true
	_item_definitions_by_id = {}
	if not FileAccess.file_exists(ITEM_DEFINITIONS_PATH):
		return _item_definitions_by_id
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(ITEM_DEFINITIONS_PATH))
	if typeof(parsed) != TYPE_ARRAY:
		return _item_definitions_by_id
	for item_value in parsed as Array:
		if typeof(item_value) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_value
		var item_id := str(item.get("id", "")).strip_edges()
		if item_id.is_empty():
			continue
		_item_definitions_by_id[item_id] = item.duplicate(true)
	return _item_definitions_by_id


func _item_definition(item_id: String) -> Dictionary:
	var definitions := _item_definition_index()
	var normalized_id := item_id.strip_edges()
	if normalized_id.is_empty() or not definitions.has(normalized_id):
		return {}
	var definition: Dictionary = definitions[normalized_id]
	return definition.duplicate(true)


func _apply_sals_forfeited_shelf_to_current_environment() -> void:
	if current_environment.is_empty() or sals_forfeited_item_ids.is_empty():
		return
	if bool(current_environment.get("meta_session", false)):
		return
	var archetype_id := str(current_environment.get("archetype_id", current_environment.get("id", ""))).strip_edges()
	var kind := str(current_environment.get("kind", "")).strip_edges()
	if archetype_id != PAWN_SHOP_ARCHETYPE_ID and kind != PAWN_SHOP_ARCHETYPE_ID:
		return
	var base_offers: Array = []
	for offer_value in SaveNormalization.normalize_item_offers(JsonCoerceScript._copy_array(current_environment.get("item_offers", []))):
		if typeof(offer_value) != TYPE_DICTIONARY:
			continue
		var offer := offer_value as Dictionary
		if bool(offer.get("forfeited_pawn_shelf", false)):
			continue
		base_offers.append(offer)
	var displayed := base_offers.duplicate(true)
	for item_value in sals_forfeited_item_ids:
		var item_id := str(item_value).strip_edges()
		if item_id.is_empty():
			continue
		var shelf_offer := _sals_forfeited_shelf_offer(item_id)
		if shelf_offer.is_empty():
			continue
		var existing_index := _offer_list_item_index(displayed, item_id)
		if existing_index >= 0:
			displayed[existing_index] = shelf_offer
		else:
			displayed.append(shelf_offer)
	current_environment["item_offers"] = displayed
	if current_environment.has("layout"):
		current_environment["layout"] = EnvironmentInstance.ensure_generated_layout(current_environment)


func _sals_forfeited_shelf_offer(item_id: String) -> Dictionary:
	var definition := _item_definition(item_id)
	if definition.is_empty():
		return {}
	var retail_price := maxi(1, int(definition.get("price_max", definition.get("price_min", 1))))
	return {
		"id": item_id,
		"display_name": str(definition.get("display_name", item_id)),
		"price": retail_price,
		"price_min": retail_price,
		"price_max": retail_price,
		"forfeited_pawn_shelf": true,
	}


static func _offer_list_item_index(offers: Array, item_id: String) -> int:
	for index in range(offers.size()):
		var offer_value: Variant = offers[index]
		if typeof(offer_value) == TYPE_DICTIONARY and str((offer_value as Dictionary).get("id", "")) == item_id:
			return index
	return -1


static func _environment_for_persistent_storage(environment: Dictionary, deep_copy: bool = true, preserve_runtime_projection: bool = false, authority: Dictionary = {}) -> Dictionary:
	return RoomStorage.project_in_steps.call(environment, deep_copy, preserve_runtime_projection, authority)


static func _strip_scenario_semantic_ephemera(environment: Dictionary) -> void:
	RoomStorage.strip_scenario_semantic_ephemera(environment)


static func scenario_restore_equivalence_snapshot(environment: Dictionary) -> Dictionary:
	return RoomStorage.scenario_restore_equivalence_snapshot(environment)


static func scenario_restore_equivalent(before: Dictionary, after: Dictionary) -> bool:
	return JSON.stringify(scenario_restore_equivalence_snapshot(before)) == JSON.stringify(scenario_restore_equivalence_snapshot(after))


func restore_trusted_scenario_semantics(trusted_environment: Dictionary) -> bool:
	return RoomStorage.restore_trusted_scenario_semantics(self, trusted_environment)


func _matching_inactive_storage_projection(key: String, environment: Dictionary) -> RefCounted:
	var cached: RefCounted = _inactive_storage_projections.get(key)
	return cached if cached != null and cached.matches(environment) else null


func _inactive_storage_projection(key: String, environment: Dictionary, declined_projection: Dictionary = {}) -> RefCounted:
	return RoomStorage.inactive_storage_projection(self, key, environment, declined_projection)


func prime_world_room_storage_projections(node_ids: Array[String] = []) -> void:
	RoomStorage.prime_projections_in_steps.call(self, node_ids)


func _prune_inactive_storage_projections(present: Dictionary, casino_rooms: bool = false) -> void:
	RoomStorage.prune_inactive_storage_projections(self, present, casino_rooms)


func _crew_pack_ledger() -> Array:
	return _crew_run_facade._crew_pack_ledger()


func _crew_unpack_ledger(value: Variant) -> Array:
	return _crew_run_facade._crew_unpack_ledger(value)


func _crew_jobs_for_save(deep_copy: bool) -> Dictionary:
	return _crew_run_facade._crew_jobs_for_save(deep_copy)


func _crew_jobs_from_save(value: Variant) -> Dictionary:
	return _crew_run_facade._crew_jobs_from_save(value)


func _crew_job_public_projection(job_value: Dictionary) -> Dictionary:
	return _crew_run_facade._crew_job_public_projection(job_value)


func _crew_state_for_save(deep_copy: bool, _opaque_hidden: bool = true) -> Dictionary:
	return _crew_run_facade._crew_state_for_save(deep_copy, _opaque_hidden)


func _crew_private_save_binding(authority_id: String, public_heist: Dictionary) -> String:
	return _crew_run_facade._crew_private_save_binding(authority_id, public_heist)


func _crew_plays_for_save(normalized_plays: Dictionary, deep_copy: bool) -> Dictionary:
	return _crew_run_facade._crew_plays_for_save(normalized_plays, deep_copy)


func _crew_recruitment_encounters_for_save() -> Dictionary:
	return _crew_run_facade._crew_recruitment_encounters_for_save()


func _crew_plays_from_save(value: Variant) -> Dictionary:
	return _crew_run_facade._crew_plays_from_save(value)


func _crew_distraction_grievance_source(liability: Dictionary) -> String:
	return _crew_run_facade._crew_distraction_grievance_source(liability)


func _crew_private_restore_failed(saved_heist: Dictionary) -> Dictionary:
	return _crew_run_facade._crew_private_restore_failed(saved_heist)


static func environment_context_snapshot(environment: Dictionary) -> Dictionary:
	var snapshot: Dictionary = {}
	for key_value in environment.keys():
		if str(key_value) == "game_states":
			continue
		snapshot[key_value] = _persistent_copy_value(environment.get(key_value))
	_strip_scenario_semantic_ephemera(snapshot)
	return snapshot


static func _persistent_copy_value(value: Variant) -> Variant:
	if typeof(value) == TYPE_DICTIONARY:
		return (value as Dictionary).duplicate(true)
	if typeof(value) == TYPE_ARRAY:
		return (value as Array).duplicate(true)
	return value


static func _compact_scratch_ticket_receipt(ticket: Dictionary, deep_copy: bool) -> Dictionary:
	var receipt := TicketPiles.compact_ticket_receipt(ticket, PORTABLE_SCRATCH_RECEIPT_FIELDS, deep_copy)
	receipt["mask_compacted"] = true
	return receipt


static func compact_portable_ticket_state(kind: String, state: Dictionary, deep_copy: bool = false) -> Dictionary:
	return TicketPiles.compact_state(kind, state, deep_copy)


static func _portable_ticket_player_state(kind: String, machine: Dictionary) -> Dictionary:
	var result := {}
	for field_value in JsonCoerceScript._copy_array(PORTABLE_TICKET_PLAYER_FIELDS.get(kind, [])):
		var field := str(field_value)
		var fallback: Variant = 0 if field.ends_with("_count") else [] if field.ends_with("pile") or field.ends_with("stack") or field.ends_with("queue") else {}
		var value: Variant = machine.get(field, fallback)
		if typeof(value) == TYPE_ARRAY:
			result[field] = (value as Array).duplicate(true)
		elif typeof(value) == TYPE_DICTIONARY:
			result[field] = (value as Dictionary).duplicate(true)
		else:
			result[field] = value
	return result


static func _apply_portable_ticket_state_to_machine(kind: String, portable: Dictionary, machine: Dictionary) -> void:
	for field_value in JsonCoerceScript._copy_array(PORTABLE_TICKET_PLAYER_FIELDS.get(kind, [])):
		var field := str(field_value)
		if portable.has(field):
			machine[field] = portable[field]


static func _inventory_item_id(entry: Variant) -> String:
	if typeof(entry) == TYPE_DICTIONARY:
		return str((entry as Dictionary).get("id", "")).strip_edges()
	return str(entry).strip_edges()


static func _numeric_effect_value(effect: Dictionary, key: String) -> int:
	var value: Variant = effect.get(key, 0)
	var value_type := typeof(value)
	if value_type == TYPE_INT or value_type == TYPE_FLOAT:
		return int(value)
	return 0


static func _environment_history_entry(environment: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for key in ["id", "archetype_id", "world_node_id", "display_name", "kind", "current_layer_id", "entered_game_clock_minutes", "departed_game_clock_minutes"]:
		if environment.has(key):
			result[key] = environment.get(key)
	return result


func _grand_casino_room_states_for_save(deep_copy: bool = true, for_encoding: bool = false, defer_projection: bool = false) -> Dictionary:
	return _grand_casino_run_facade._grand_casino_room_states_for_save(deep_copy, for_encoding, defer_projection)


static func _is_pending_triggered_talk(value: Variant) -> bool:
	if typeof(value) != TYPE_DICTIONARY:
		return false
	var source: Dictionary = value as Dictionary
	var event_id := str(source.get("event_id", source.get("id", ""))).strip_edges()
	return not event_id.is_empty() and str(source.get("presentation", "modal")).strip_edges().to_lower() == "talk"


static func _normalize_pending_bag_marker(value: Variant) -> Dictionary:
	return SaveNormalization.normalize_pending_bag_marker(value)


func _drunk_luck_bonus() -> int:
	if drunk_level >= 85:
		return 5
	if drunk_level >= 65:
		return 4
	if drunk_level >= 45:
		return 3
	if drunk_level >= 25:
		return 2
	if drunk_level >= 12:
		return 1
	return 0


func _alcohol_dependency_penalty(gap: int) -> int:
	if gap >= 70:
		return 6
	if gap >= 50:
		return 4
	if gap >= 30:
		return 3
	if gap >= 15:
		return 2
	if gap >= 5:
		return 1
	return 0


static func action_authority_table_binding(state_key: String, environment: Dictionary) -> String:
	var clean_state_key := state_key.strip_edges()
	var game_id := clean_state_key.get_slice(":", 0)
	if game_id.is_empty():
		game_id = "unknown"
	var binding := "%s:%s:%s" % [game_id, str(environment.get("id", "unknown")), str(environment.get("archetype_id", "unknown"))]
	if not clean_state_key.is_empty() and clean_state_key != game_id:
		binding += ":%s" % clean_state_key
	return binding


func _fractional_bankroll_limit(divisor: int) -> int:
	if bankroll <= 0:
		return 0
	return maxi(1, bankroll / maxi(1, divisor))


func _refresh_economy(defer_bankroll_zero: bool = false) -> void:
	_mark_money_changed()
	if run_status == RUN_STATUS_ENDED or run_status == RUN_STATUS_FAILED:
		return
	var economy_balance := bankroll + grand_casino_chips if _is_grand_casino_environment(current_environment) else bankroll
	if economy_balance <= 0:
		if defer_bankroll_zero or closing_time_forced_travel_required() or has_pending_paid_game_resolution():
			bankroll = 0
			economic_state = "insolvent"
			return
		fail_run(FAILURE_BANKROLL_ZERO, BANKROLL_ZERO_FAILURE_MESSAGE)
	elif not debt.is_empty() and economy_balance < DEFAULT_BANKROLL:
		economic_state = "distressed"
		run_status = RUN_STATUS_ACTIVE
	elif economy_balance < DEFAULT_BANKROLL / 2:
		economic_state = "volatile"
		run_status = RUN_STATUS_ACTIVE
	elif economy_balance >= DEFAULT_BANKROLL * 2:
		economic_state = "growing"
		run_status = RUN_STATUS_ACTIVE
	else:
		economic_state = "stable"
		run_status = RUN_STATUS_ACTIVE
	if run_status == RUN_STATUS_ACTIVE:
		run_failure_reason = FAILURE_NONE
		run_failure_message = ""


func has_pending_paid_game_resolution() -> bool:
	var pool_wager: Dictionary = narrative_flags.get(BarPoolWager.RECORD, {})
	return pool_wager.get("phase") == "cash_rack" \
		or _blackjack_authority_has_unsettled_wager() \
		or _pull_tab_has_pending_resolution() \
		or _scratch_ticket_has_pending_resolution() \
		or has_working_craps_wagers() \
		or has_pending_coin_pusher_resolution()


func has_pending_coin_pusher_resolution() -> bool:
	var states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var machine: Dictionary = states.get("coin_pusher", {}) if typeof(states.get("coin_pusher", {})) == TYPE_DICTIONARY else {}
	if str(machine.get("schema", "")) != "coin_pusher_discrete_pile":
		return false
	return typeof(machine.get("paid_drop_pending")) == TYPE_BOOL and bool(machine.get("paid_drop_pending", false)) and int(machine.get("total_cost", 0)) > 0 \
		or int(machine.get("tray_value", 0)) > 0


static func pull_tab_ticket_resolution_pending(ticket_state: Dictionary) -> bool:
	for field in ["tray_stack", "ticket_stack", "winner_pile"]:
		var tickets: Variant = ticket_state.get(field, [])
		if typeof(tickets) == TYPE_ARRAY and not (tickets as Array).is_empty():
			return true
	return false


static func scratch_ticket_resolution_pending(ticket_state: Dictionary) -> bool:
	var active: Variant = ticket_state.get("active_ticket", {})
	if typeof(active) == TYPE_DICTIONARY and _scratch_ticket_is_unresolved(active):
		return true
	for field in ["tray_stack", "pending_queue"]:
		var tickets: Variant = ticket_state.get(field, [])
		if typeof(tickets) != TYPE_ARRAY:
			continue
		for ticket in tickets:
			if typeof(ticket) == TYPE_DICTIONARY and _scratch_ticket_is_unresolved(ticket):
				return true
	var winners: Variant = ticket_state.get("winner_pile", [])
	if typeof(winners) == TYPE_ARRAY:
		for ticket in winners:
			if typeof(ticket) == TYPE_DICTIONARY and not str(ticket.get("id", "")).is_empty() and int(ticket.get("payout", 0)) > 0:
				return true
	return false


static func _scratch_ticket_is_unresolved(ticket: Dictionary) -> bool:
	return not str(ticket.get("id", "")).is_empty() and int(ticket.get("price", 0)) > 0 and not bool(ticket.get("settled", false))


func _scratch_ticket_has_pending_resolution() -> bool:
	for ticket: Dictionary in narrative_flags.get(ScratchTicketWallet.POCKET, {}).values():
		if not str(ticket.get("id", "")).is_empty() and not ScratchTicketWallet.spent(ticket):
			return true
	for wrapper: Dictionary in narrative_flags.get("sealed_container_cargo", {}).values():
		if wrapper.get("product", "") in ["pack", "bundle", "booster"]:
			return true
	var player_state := portable_ticket_state("scratch_tickets", current_environment)
	if not player_state.is_empty():
		return scratch_ticket_resolution_pending(player_state)
	var states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var machine: Dictionary = states.get("scratch_tickets", {}) if typeof(states.get("scratch_tickets", {})) == TYPE_DICTIONARY else {}
	return scratch_ticket_resolution_pending(machine)


func _pull_tab_has_pending_resolution() -> bool:
	var player_state := portable_ticket_state("pull_tabs", current_environment)
	if not player_state.is_empty():
		return pull_tab_ticket_resolution_pending(player_state)
	var states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var machine: Dictionary = states.get("pull_tabs", {}) if typeof(states.get("pull_tabs", {})) == TYPE_DICTIONARY else {}
	return pull_tab_ticket_resolution_pending(machine)


func _blackjack_authority_has_unsettled_wager() -> bool:
	var game_states: Dictionary = current_environment.get("game_states", {}) if typeof(current_environment.get("game_states", {})) == TYPE_DICTIONARY else {}
	var table: Dictionary = game_states.get("blackjack", {}) if typeof(game_states.get("blackjack", {})) == TYPE_DICTIONARY else {}
	if bool(table.get("barred", false)):
		return false
	var ledger: Dictionary = table.get("_blackjack_action_authority", {}) if typeof(table.get("_blackjack_action_authority", {})) == TYPE_DICTIONARY else {}
	var session: Dictionary = ledger.get("session", {}) if typeof(ledger.get("session", {})) == TYPE_DICTIONARY else {}
	var hands: Array = session.get("player_hands", session.get("blackjack_hands", [])) if typeof(session.get("player_hands", session.get("blackjack_hands", []))) == TYPE_ARRAY else []
	return bool(session.get("bankroll_wager_debited", false)) \
		and int(session.get("wager_debited", 0)) > 0 \
		and not hands.is_empty()


func _world_only_without_crew_live_table_base_record(records: Array) -> Array:
	if str(current_environment.get("archetype_id", "")) not in GRAND_CASINO_ARCHETYPE_IDS \
			or not JsonCoerceScript._copy_array(current_environment.get("event_ids", [])).has("heist_live_table"):
		return records
	var heist := CrewHeistModelScript.normalize_state(crew_heist_state)
	if str(heist.get("status", "")) not in [CrewHeistModelScript.STATUS_PLAY, CrewHeistModelScript.STATUS_INTERVIEW]:
		return records
	var owners := 0
	for row_value in JsonCoerceScript._copy_array(current_environment.get("runtime_object_manifest_entries", [])):
		var row := JsonCoerceScript._copy_dict(row_value)
		if str(row.get("object_id", "")) == "event:heist_live_table" \
				and str(row.get("runtime_owner", "")) == "crew_heist_live_table":
			owners += 1
	if owners != 1:
		return records
	var result: Array = []
	for record_value in records:
		var record := JsonCoerceScript._copy_dict(record_value)
		if str(record.get("object_id", "")) == "event:heist_live_table" \
				and str(record.get("source_id", "")) == "heist_live_table" \
				and str(record.get("object_type", "")) == "event" \
				and str(record.get("manifest_family", "")) == "scenario" \
				and str(record.get("slot_family", "")) == "scenario":
			continue
		result.append(record_value)
	return result
