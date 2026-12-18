# Inside Beat the House

[Play or build](../README.md) · [Game rules](design/game_design_record.md) · [Active work](../TODO.md)

A player can leave a table, spend the evening across town, save, and come back.
That makes the distinction between a run, a table and a view important. Each game
defines its rules. The run records the outcome. A view can redraw it as often
as it needs to.

```mermaid
flowchart TD
    Scene["main.tscn"] --> UI["FoundationMain"]
    Room["PixelSceneCanvas"] -->|room input| UI
    Table["GameSurfaceCanvas"] -->|table input| UI
    UI -->|route action| Game["GameModule"]
    Registry["GameModuleRegistry"] -->|create from game definition| Game
    Game -->|apply rules| State["RunState"]
    UI -->|travel and progression| State
    State -->|snapshot| Save["SaveService"]
    Save -->|restore| State
    UI -->|room snapshot| Room
    UI -->|table presentation| Table
```

## Follow a wager

1. [The main scene](../scenes/main.tscn) creates [FoundationMain](../scripts/ui/foundation_main.gd).
   [GameSurfaceCanvas](../scripts/ui/game_surface_canvas.gd) emits
   `surface_action` for a button and `surface_pointer_action` for gestures
   such as a Blackjack peek or a roulette nudge.
   [Table commands](../scripts/ui/foundation/tables/table_commands.gd) route
   the intent. The [wager gate](../scripts/ui/foundation/tables/wager_gate.gd)
   handles confirmation before a player risks their remaining bankroll. It
   checks the pending Slot autoplay bet against the current bankroll and
   stake. [Choice popups](../scripts/ui/foundation/dialogue/popup_choices.gd)
   display the quoted amount and handle focus and button presses.
   The gate keeps a single `PendingWager`. Confirmation consumes it before
   dispatch, so a second press cannot charge the player twice.
2. [Game definitions](../data/games/games.json) name their scripts.
   [GameModuleRegistry](../scripts/core/game_module_registry.gd) creates the
   module. Some games use a smaller room representation until the player sits down.
3. Trace `resolve_with_context` in [GameModule](../scripts/core/game_module.gd)
   into the [specific game](../scripts/games/). The action receives a run,
   environment, random stream and surface state. For a Blackjack delivery, also
   follow [SealedActionHost](../scripts/ui/sealed_action_host.gd) and the
   [action ledger](../scripts/core/blackjack_action_authority.gd).
4. [RunState](../scripts/core/run_state.gd) holds the bankroll, table state,
   progression and random state. For a foreground action or a confirmed
   background wager, `Settlement` in TableCommands keeps the rollback data
   until the turn commits. A failed turn restores the prior state. A sealed
   action that already committed skips the second application.
5. [SurfaceRefresh](../scripts/ui/foundation/tables/surface_refresh.gd) routes
   the result to dialogue, sound and the [HUD](../scripts/ui/foundation/presentation/status_hud.gd).
   The HUD can hold the displayed balance until the reveal finishes.
   Reopening the table must never apply a payout twice.
   [Money round-trip tests](../tests/test_money_roundtrip.gd) exercise this boundary.

If a player opens [Practice](../scripts/ui/foundation/menus/practice.gd)
immediately after Deal, the original table can miss its scheduled HUD update.
On return, [UI recovery](../scripts/ui/foundation/session/ui_recovery.gd)
restores the game, machine key and clock first. SurfaceRefresh schedules a new
update for that table. The old callback expires and the original debit stands.

## Take a trip and continue the run

Start with [the city menu](../scripts/ui/foundation/travel/city_travel.gd)
for a destination selection and [travel rules](../scripts/core/run/world/travel_routes.gd)
for eligibility and cost. [Arrival](../scripts/ui/foundation/travel/travel_arrival.gd)
keeps the destination, fare and rollback snapshot together in a `Trip`.
The completion callback uses that trip's departure state, even if the player
has moved on to another screen. [Room entry](../scripts/core/run/rooms/room_entry.gd)
installs the destination. [The travel transition](../scripts/ui/foundation/travel/travel_transition.gd)
handles what the player sees during the trip.

For a ride offered during dialogue, [the offer model](../scripts/core/character_offer_model.gd)
checks the fare, route and active home. Both the preview and arrival use these
rules, since the trip can cross a closing time.

[UI recovery](../scripts/ui/foundation/session/ui_recovery.gd) takes a
checkpoint before a transition that can fail. The wager, choice popup, HUD,
pending refresh and autosave queue each supply their own state. A refused trip
restores the previous room and keeps a paid spin settled. These checkpoints
live only for the transition.

For a save during play, start at [autosaves](../scripts/ui/foundation/session/autosaves.gd).
For Continue, start at [session loading](../scripts/ui/foundation/session/load_session.gd).
[SaveService](../scripts/core/save_service.gd) asks the run for a snapshot.
[Run persistence](../scripts/core/run/persistence/run_persistence.gd) gathers the values
and applies restored data to the same state owner.
[RunStateSchema](../scripts/core/run_state_schema.gd) lists persisted fields,
integer conversions and legacy inputs. [RunSaveCodec](../scripts/core/run_save_codec.gd)
packs the data. [DurableStore](../scripts/core/durable_store.gd) handles file writes.

When adding a run field, decide whether it must survive travel, rollback and a
cold Continue. These are separate paths. Keep display caches out of saves and
check both a missing field from an older save and a populated field from a new
one. [Travel](../tests/test_travel.gd) reopens the save in a second process
through [the suite runner](../tests/run_all.gd). [Terminal persistence](../tests/test_terminal_persistence.gd)
covers the end of a run.

## Where to make a change

| Player experience | Start here | What stays with the owner |
| --- | --- | --- |
| A button opens a menu, starts travel or resumes a table | [Scene controllers](../scripts/ui/foundation/) | `FoundationMain` owns the scene lifetime, controls, active run and transitions. Each controller belongs to one scene. |
| An action changes a room, spends money or advances time | [Run rules](../scripts/core/run/) | `RunState` owns the fields and signals. Its helpers take the current run explicitly, including when the caller is preparing a detached candidate. |
| A character moves, a cabinet animates or an object displays actions | [Room drawing and interaction](../scripts/ui/pixel_scene/) | [PixelSceneCanvas](../scripts/ui/pixel_scene_canvas.gd) owns frame scheduling, input and layer order. Its helpers draw on the same Control. |
| A designer places a cabinet or reviews a room | [Placement editor](../scripts/ui/pixel_scene/placement_editor.gd) | The editor handles edits and previews. [Slot selection and filtering](../scripts/ui/pixel_scene/placement_slots.gd) supply the counts and rows shown in the [panel](../scripts/ui/pixel_scene/placement_panel.gd). |
| A table looks wrong after a valid payout | [Table surface](../scripts/ui/game_surface_canvas.gd) and [game implementations](../scripts/games/) | Presentation reads the result. Check the saved balance independently of the animation. |
| A change affects a new run or a generated destination | [Run generator](../scripts/core/run_generator.gd), [content library](../scripts/core/content_library.gd) and [data](../data/) | A seed and the same decisions must reproduce the run. Keep visual randomness separate from the simulation stream. |

## Changing a boundary

- Search for the method name in scripts, tests and tools, including quoted
  names. Godot can invoke a signal callback, a deferred call or a test override
  without a direct call at the definition site.
- Move one responsibility per commit. Keep the rule and its private helpers
  together. Preserve the scene or run entry point if saves, signals, callers or
  subclasses depend on it.
- Connect signals to the controller that handles them in the
  [screen builder](../scripts/ui/foundation_screen_builder.gd).
  [Input policy](../scripts/ui/foundation/presentation/input_policy.gd)
  determines what blocks a command and when simulation pauses.
  [Scene overlays](../scripts/ui/foundation/presentation/scene_overlays.gd)
  displays the reason, restores focus and handles Cancel.
- For room changes, keep motion alive with the pointer still and the placement
  panel open. [The animation check](../scripts/tests/animation_liveness_without_pointer_check.gd)
  exercises both rooms and games.
- Run the [headless checks](../README.md#tests). For a rule change, update its
  [design decision](design/game_design_record.md) and the test that exercises
  the player outcome.
