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

- Ship a stable 0.7.0 playtest build for outside testers.
- Keep Web city frames within 33 ms at 4× Chromium CPU throttling during map pans,
  inspection, the Motel–Bar–Motel switch and the full 3D ride on an idle host.
- Sustain 30 fps on the Web city map on a physical integrated GPU at 1280×720
  with 4× antialiasing and normal motion during browsing, travel and arrival.
- Review the 16 remaining room briefs, then send the package to the artist.

## Bugs

Include the in-game steps and what the player sees.

- On Windows, the first Gold Blackjack Deal after Linda awards Silver has closed the game.
  The original crashes have no faulting stack, and the same route has since completed.
- Stay at Underground Blackjack through 2:30 a.m. or 4 a.m. on the game clock.
  The table pauses while all three rooms change scenarios. Paid hands survive the change.
- Play Underground Blackjack at maximum Drunk on Windows with software graphics.
  Deal and Stand can feel slow even between room changes.
- Inspect a destination on the Web city map with software graphics. The map can pause for seconds.
- Resolve a table encounter on Web, then resume play. The first frame after the choice can stall.
- Roll Bar Dice repeatedly at the Kitty Cat Lounge on Web or in Home practice on Windows.
  A polygon can fail to draw during the roll. The dice still resolve.
- On Windows, open Bar Dice on the Home TV and win the first hand. The room can announce
  closing time and leave Double on screen without letting you risk the prize.
- Open the Web game on a slower phone, then press Play as soon as the title
  room appears. The title can take tens of seconds to appear, followed by another long wait to play.
- Travel to the Gas Station Casino on Web and play Slot. Starting a spin or
  autosaving between spins can briefly freeze the cabinet.
- Confirm the first Roulette spin on Web. The wheel can pause before it starts.

## Decide (Erik)

- What should each item do? Choose new effects for Lucky Penny and Ledger Pencil
  and decide whether to keep Bumper Battery’s unused boost.
- Should the Whale Game and the full Crew trust climb return? The Whale Game
  remains unfinished in normal play.
- Should we shorten the Count from 389 actions to the planned 150–350?
- What should the scenario polish pass cover?
- Should the layered room music on `test` ship? Compare the Gas Station Casino mix
  with main and c06 through heat, showdown and a win. The Web music adds about 46 MB.

## Later

### 1.0 (Act 1)

- Give the other off-screen talk events a visible speaker or a phone or note framing.
- Refine Home so first-time players understand how to leave the House, inspect or use
  an object, place bags, set loadouts, pawn items and use the binder.
- Build a Steam demo of the first night that ends at the Grand Casino door with a wishlist card.

### Performance and reliability

- Shorten the Web pause after Skip Tutorial while a new Apartment run loads.
- Clear the browser console error when the Crystal Ball changes its tip and plays the chirp.
- After the playtest, review the 16 UI controller pairs that call each other so changes to one screen
  are less likely to affect another.
- Bring Windows return-trip spikes below about 50 ms and check Compatibility
  startup on lower-end GPUs.
- Reduce first city draw and travel spikes in the pinned single-thread Web export.
  Forced shutdown can log a worker cleanup error after travel and Continue have finished.
- Smooth out Windows pauses on Craps throws and payouts.
  The profiler requests a missing roll sound. Playable Practice throws use separate cues.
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
- Finish room placement after the new art arrives. So far, 19 of 75 layouts are saved.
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
