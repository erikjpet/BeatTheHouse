# Inside Beat the House

[Play or build](../README.md) · [Game rules](design/game_design_record.md) · [Active work](../TODO.md)

A player can leave a table, take a cab across town and reload the run.
The game decides the outcome once. The run keeps the balance. A view
can redraw it as often as it needs to.

## Follow a wager

[Godot](../project.godot) loads [the main scene](../scenes/main.tscn).
[FoundationMain](../scripts/ui/foundation_main.gd) connects the active run to
the [controllers](../scripts/ui/foundation/) that handle player actions.
The diagram follows a wager that risks the last of the player’s bankroll.

```mermaid
flowchart TD
    Table["GameSurfaceCanvas"] -->|button or gesture| Command["TableCommands"]
    Command -->|quote| Gate["WagerGate"]
    Gate -->|cancel| Cancel["Keep the stake"]
    Gate -->|confirm| Game["Game module resolves the action"]
    Game -->|result| Commit["TableCommands tries to commit the turn"]
    Commit -->|turn fails| Rollback["Restore prior state"]
    Commit -->|success| State["RunState retains the outcome"]
    State -->|present result| View["SurfaceRefresh and HUD"]
    State -->|save run| Save["Autosaves and SaveService"]
```

1. [GameSurfaceCanvas](../scripts/ui/game_surface_canvas.gd) emits
   `surface_action` for a button and `surface_pointer_action` for gestures
   such as a Blackjack peek or a roulette nudge.
   [Table commands](../scripts/ui/foundation/tables/table_commands.gd) route
   the action. The [wager gate](../scripts/ui/foundation/tables/wager_gate.gd)
   checks the current bankroll and stake, even during Slot autoplay.
   The [popup](../scripts/ui/foundation/dialogue/popup_choices.gd) displays
   the quote. Confirmation consumes the single `PendingWager` before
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
   progression and random state. Foreground actions and confirmed background
   wagers share `TableCommands._commit`. A failed turn calls
   `Settlement.rollback`. An action that the game has already committed
   skips the second application.
5. [SurfaceRefresh](../scripts/ui/foundation/tables/surface_refresh.gd) routes
   the result to dialogue, sound and the [HUD](../scripts/ui/foundation/presentation/status_hud.gd).
   The HUD can hold the displayed balance until the reveal finishes.
   [Money round-trip tests](../tests/test_money_roundtrip.gd) check
   that reopening the table cannot pay the same wager twice.

If a player opens [Practice](../scripts/ui/foundation/menus/practice.gd)
immediately after Deal, the original table can miss its scheduled HUD update.
On return, [UI recovery](../scripts/ui/foundation/session/ui_recovery.gd)
restores the game, machine key and clock first. SurfaceRefresh schedules a new
update for that table. The old callback expires and the original debit stands.

## Take a trip and continue the run

Travel needs a temporary checkpoint for a failed journey and a durable
save for Continue.

```mermaid
flowchart TD
    Trip["Travel request"] --> Check["In-memory checkpoint"]
    Check -->|trip refused| Restore["Restore run and views"]
    Check -->|arrival succeeds| Arrive["Enter destination"]
    Arrive -->|save| Disk["Saved run"]
    Disk -->|Continue in a fresh process| Load["Restore run and rebuild views"]
```

The [city menu](../scripts/ui/foundation/travel/city_travel.gd) offers destinations.
[Travel rules](../scripts/core/run/world/travel_routes.gd) set eligibility and cost.
[Arrival](../scripts/ui/foundation/travel/travel_arrival.gd) keeps the destination,
fare and departure state in a `Trip` so a screen change cannot redirect
the callback. [Room entry](../scripts/core/run/rooms/room_entry.gd) installs the
destination. The [travel transition](../scripts/ui/foundation/travel/travel_transition.gd)
handles what the player sees.

For a ride offered during dialogue, [the offer model](../scripts/core/characters/character_offer_model.gd)
checks the fare, route and active home. Both the preview and arrival use these
rules, since the trip can cross a closing time.

[UI recovery](../scripts/ui/foundation/session/ui_recovery.gd) coordinates
the checkpoint. The [room](../scripts/ui/pixel_scene_canvas.gd) and
[table](../scripts/ui/game_surface_canvas.gd) canvases each implement
`capture_checkpoint` and `restore_checkpoint`. Keep camera state and cache
rebuilds with the canvas that uses them. A refused trip restores the previous
room and keeps a paid spin settled.

For a save during play, start at [autosaves](../scripts/ui/foundation/session/autosaves.gd).
For Continue, start at [session loading](../scripts/ui/foundation/session/load_session.gd).
[SaveService](../scripts/core/persistence/save_service.gd) asks the run for a snapshot.
[Run persistence](../scripts/core/run/persistence/run_persistence.gd) gathers the values
and applies restored data to the same state owner.
[RunStateSchema](../scripts/core/persistence/run_state_schema.gd) lists persisted fields,
integer conversions and legacy inputs. [RunSaveCodec](../scripts/core/persistence/run_save_codec.gd)
packs the data. [DurableStore](../scripts/core/persistence/durable_store.gd) handles file writes.

When adding a run field, decide whether it must survive travel, rollback and
Continue. Keep display caches out of saves. Check both a missing field from
an older save and a populated field from a new one. The [suite runner](../tests/run_all.gd)
starts [Travel](../tests/test_travel.gd) twice to verify a cold Continue.
[Terminal persistence](../tests/test_terminal_persistence.gd) covers the end of a run.

## Draw a frame

Rooms and tables animate on every frame, but most of the picture stands still.
[PaintLayers](../scripts/ui/paint_layers.gd) keeps the still art on the GPU, so
a frame only sends what moved. Each canvas owns one painter called `ink` and
passes it to its drawing code.

- `still(key, stamp, paint)` paints once and keeps the result until the stamp
  changes. Moving a still, such as a character's body, does not repaint it.
- `live(paint)` repaints on every frame. Use it inside a still for the part
  that moves. Painted order is always kept.
- On a table, call `surface_still` and `live` on the canvas. A new table state
  repaints every still. A state value that changes many times a second belongs in
  `GameModule.surface_moving_state()`. A still that shows such a value needs
  `surface_state_stamp(key)` in its stamp.
- A still that reads an animation clock repaints on every frame. Forgetting to
  mark motion costs speed but never freezes the picture. Ask
  `surface_animation_active` or `surface_passed` when the art only needs to know
  whether something is running or done. It then repaints once, when the answer changes.
- Draw through `ink`. A `draw_*` call on the canvas itself lands under all kept art.

The canvases still schedule every frame on their own. Keeping art changes what a
frame costs, never whether it happens. With
[low processor mode](../scripts/core/user_settings.gd) a screen where nothing
moves is not drawn again.

The room behind an open table keeps its view while the same people and things
stand in it. `EnvironmentInteractionViewModel.room_signature()` decides that.
`PixelSceneCanvas.apply_room_feedback()` passes on Heat, the clock and the last result.

## Where to make a change

Follow a feature across folders. The [ticket market](../scripts/core/tickets/)
sets prices. The [counter](../scripts/games/scratch_tickets/scratch_ticket_counter.gd)
handles the queue and redemption. The [sales script](../scripts/games/scratch_tickets/scratch_ticket_sales.gd)
covers purchases, gifts and filing. The [game](../scripts/games/scratch_tickets.gd)
adds input and drawing. Web loads these scripts in separate frames.
[Ticket views](../scripts/ui/tickets/) display packs and quotes.
The [game catalog](../data/games/games.json) points to the entry scripts in
`scripts/games/`. Some artwork and [trailer recipes](../branding/content-packages/)
also load scripts by path. Check those references before moving a script.

| Player experience | Start here | What stays with the owner |
| --- | --- | --- |
| A button opens a menu, starts travel or resumes a table | [Scene controllers](../scripts/ui/foundation/) | `FoundationMain` owns the scene lifetime, controls, active run and transitions. Each controller belongs to one scene. |
| A new run needs different defaults | [Run configuration](../scripts/ui/foundation/session/run_configuration.gd) | The start screen shows the seed, available save and challenge choices. [Main menu](../scripts/ui/foundation/menus/main_menu.gd) handles player confirmation. |
| A scenario changes who or what appears | [Scenario rules](../scripts/core/scenarios/) and [room models](../scripts/core/rooms/) | The [room views](../scripts/ui/rooms/) turn the current room into visible actions. |
| An item carries over between runs | [Collection](../scripts/core/collection/) and [inventory screens](../scripts/ui/collection/) | The collection owns permanent rewards. [Run persistence](../scripts/core/run/persistence/) owns the current run snapshot. |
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
