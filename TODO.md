# Beat the House · Backlog

Erik owns this list. The project is in refinement. Improve existing features,
tests and documentation. Start a new feature only when Erik puts it in **Now**.

## Rules

1. Describe one player outcome per item in one or two lines. Omit test procedures,
   IDs, commit hashes, dates, report links and status labels.
2. Limit Now to 5 items, Bugs to 15, Decide to 8 and Later to 25. Finish, combine
   or drop an item before adding to a full section.
3. A bug needs steps that reveal it in the game. Keep requests for checks,
   qualification, reconciliation or more coverage out of Bugs.
4. Remove completed items. Record the work in commits and [the changelog](CHANGELOG.md).
5. Only Erik moves items into Now or out of Decide. Contributors can add to Bugs
   and Later within the limits and must mention additions in their summary.
6. Put plans longer than two lines in a commit message or pull request. Keep this
   file as the only task list.

## Now

- Keep Web city frames within 33 ms at 4× Chromium CPU throttling during map pans,
  inspection, the Motel–Bar–Motel switch and the full 3D ride on an idle host.
- Sustain 30 fps on the Web city map on a physical integrated GPU at 1280×720
  with 4× antialiasing and normal motion during browsing, travel and arrival.
- Review the 16 remaining room briefs, then send the package to the artist.

## Bugs

Include the in-game steps and what the player sees.

- Start a run after visiting Sal and quit while the city loads. The game crashed once
  during automated shutdown. A player crash is unconfirmed.
- On Web with 2 GiB for Chromium, follow the Motel parking lot tip and take a taxi
  to the Punchline. Near arrival the tab can crash or ask you to reload.
- On Windows, the first Gold Blackjack Deal after Linda awards Silver has closed the game.
  The original crashes have no faulting stack, and the same route has since completed.
- Play Underground Blackjack at maximum Drunk on Windows with software graphics.
  Deal and Stand can feel slow even between room changes.
- Inspect a destination on the Web city map with software graphics. The map can pause for seconds.
- Resolve a table encounter on Web, then resume play. The first frame after the choice can stall.
- Open the Web game on a slower phone, then press Play as soon as the title
  room appears. The title can take tens of seconds to appear, followed by another long wait to play.
- Travel to the Gas Station Casino on Web and play Slot. Starting a spin or
  autosaving between spins can briefly freeze the cabinet.
- On Web, open Roulette in the practice console with the default seed. Bet $1 on zero five times.
  The fifth spin shows Retry and Cancel. Retry leaves the bet on the table without spinning.
- On Web at 1280×720, enter the Gas Station Casino during Tour Bus Stop with room guides on.
  “Review responses” under Side Door and “Loose ticket basket” extend past their boxes.
- Start in a Motel Room you don’t own and inspect Storage. It tells you to store
  items there even though Storage is locked.
- Start in the House on Web at 1280×720 with guides on. When Side-Bet Chart and
  Counter’s Notes appear together, one pickup label covers part of the other.
- Inspect Slot at the Gas Station Casino on Web at 1280×720. The risk advice
  stops at “keep your roll without” and leaves out “Heat”.
- Inspect the closed side door beside Ox at the Punchline. The title and
  description both say “Environment Layer”.

## Decide (Erik)

- What should each item do? Choose new effects for Lucky Penny and Ledger Pencil
  and decide whether to keep Bumper Battery’s unused boost.
- Should the Whale Game and the full Crew trust climb return? The Whale Game
  remains unfinished in normal play.
- Should we still shorten the Count? One early run took 389 actions. Recent automated wins
  take 240–290, inside the planned 150–350.
- What should the scenario polish pass cover?

## Later

### 1.0 (Act 1)

- Connect the demo end card to the Steam wishlist and Discord invite when both links are available.

### Performance and reliability

- Shorten the Web pause after Skip Tutorial while a new Apartment run loads.
- After the playtest, review the 16 UI controller pairs that call each other so changes to one screen
  are less likely to affect another.
- Check Windows Compatibility startup on lower-end GPUs.
- Reduce first city draw and travel spikes in the pinned single-thread Web export.
  Forced shutdown can log a worker cleanup error after travel and Continue have finished.
- Lower the Web game’s memory use for phones. The title screen holds about 600 MB, mostly game
  code that loads up front. Load a game’s code when the player first opens it.
- Fix Gold Card solver routes that stall on Linda’s final tier with small recovery wagers.

### Player sessions

- Have five first-time players try the House exit, inspect-only object and bag
  placement with the default room guides.
- Have a first-time player try [Rourke’s showdown](docs/design/grand_casino_endgame_design.md#encounter-presentation)
  on a narrow touch screen with reduced motion and muted audio.
- Play a run on a real phone in landscape to check touch selection and the new inventory icons.

### Release and promotion

- Recover the original game revision, takes, art and final audio for the
  [Ticket Shelf post](branding/content-packages/c01-ticket-shelf/SOURCES.md) before rendering it again.
- Clear artwork, city data, sound and trailer rights for sale and promotion. Disclose generated
  assets and simulated gambling in the Steam survey and confirm age ratings and territories.
- Prepare Steam capsules, library art, five distinct 1080p gameplay screenshots and a current gameplay trailer.
- Play the Windows and Web releases for 15 minutes each. On a clean Steam install, check a paid trip,
  Underground and Gold Blackjack, Coin Pusher, Home rewards, Save and Continue, and an older save.
- Erik reviews the voice and copy of all 0.6 text by hand.

### Rooms, progression and content

- Have characters walk between spots in all 45 scenarios. Include the Delta Queen
  captain, guard and wedding party as well.
- Have the artist draw all 20 rooms, then the 12 travel doorways.
- Finish room placement after the new art arrives. So far, 26 of 75 layouts are saved.
- Add more object spots per room.
- Match the 3D venue frontages and curb positions to the illustrated arrivals so the city ride
  and the walk to the door play as one continuous shot.
- Review balance across systems before shipping any item changes.

## Not now

- After 1.0: Build Act 2 from the handoff saved at Act 1 victory.
- After 1.0: Build heist C “The Jackpot Job” and heist D “Lights Out” from their designs.
  The long-term goal is one heist per Crew member.
- After 1.0: Build the Grand Casino “High-Limit Invitational” scenario from its design.
- After 1.0: Add an in-game Daily Challenge leaderboard with no online service.
- Android and iOS builds need signing accounts.
- Before enabling Steam inventory, validate the private App ID catalog, authoritative grants
  and exchanges, listing eligibility and cross-device ownership against the economy audit.
- Online leaderboards and achievements.
- Trailer and devlog.
- Controls page, rebinding, rebet in more games, faster tables, more save slots,
  translations and collection sorting.
