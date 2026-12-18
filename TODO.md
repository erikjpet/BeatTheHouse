# Beat the House - TODO

## Now

- [x] Register the missing Crystal Ball tip sound triggered by guidance updates during the Back Room duel.

- [ ] Replace blackjack sight rays with soft light on the felt and show when the hidden card leaves the dealer’s view at every table.


- [x] Batch Dive Bar bottle saves, keep the first bottle responsive during a swipe, and save currency finds without rebuilding the collection.

- [x] Restore the blackjack dealer spotlight, focus the table within each live venue and clarify wagering, hand controls and peeking.

- [x] Make Dive Bar bottle swipes work on touchscreens and give impacts distinct shapes and lighter rendering.

- [x] Let players drag the cue ball to open felt in pool Free Play.

- [x] Make Dive Bar bottle prizes rare, and add register change that pays out one gold per 100 cents.

- [x] Give blackjack a salon table, animated card and chip handling, synchronized sound and a timed hole-card peek.

- [x] Rebuild Bar Dice as High Five duels against three regulars with shared Craps dice and salon controls. Verify wagers, streak bonuses and Continue.

- [x] Restore the Games and Environments fixtures on NEXT while keeping the player release gates.

- [x] Give Dive Bar bottles distinct glass and drinks, and vary their break animation with the height of the fall and direction of the hit.

- [x] Charge and release a roulette nudge, read the room for heat, and give the ball livelier rebounds.

- [x] Keep roulette at a steady pace, add varied pocket skips and let the player nudge the ball once during landing.

- [x] Draw Dive Bar bottle spray in front of the lower bottle shelf and behind the main counter. Add distinct shatter and prize collection sounds.

- [x] Smooth the roulette launch, close-up and return to payout while keeping the enlarged wheel and fixed bets.

- [x] Make Dive Bar menu bottles break behind the counter, with visible glass, liquid and reward reveals at its base.

- [x] Keep roulette bets, hit areas and patron chips fixed through the spin. Enlarge the wheel and seat patrons along the far rail.

- [x] Speed up the Apartment and trigger fixture animations on hover. Keep touch interactions.

- [x] Bring Luke's Apartment into the playable home. Keep current home actions and enter rooms without an avatar.

- [x] Polish Dive Bar menu focus and fixture labels, and add persistent numbered bottles with collectible, gold and sealed scratch rewards for Home.
- [x] Keep roulette bets and patron tells visible through the wheel close-up and give each spin its own physical sound cues.
- [x] Dress characters throughout the game in simple, layered outfits grounded in their roles and identities.

- [x] Rebuild roulette with a 3D wheel, simulated ball and divider contacts, a new betting table and spin close-up. Preserve the 60/40 wheel bias, green magnet and cheats.

- [x] Update the Crystal Ball hint in the same room and cue the player when it changes.
- [x] Cycle Crystal Ball completion paths with Ask Again and show a recommended playstyle for each path.
- [x] Guide Collector runs to a sealed First Edition scratch bundle or booster box and a winning exit.
- [x] Add a home binder chase target and a Crystal Ball Chaser path for finding that print.
- [x] Crystal Ball: shipped run-solver engine, next-step checklist item, fortune teller and fortune cookie. Verified First Night and the desktop and phone Web reveal.
- [x] Recheck Gold study seed STUDY-E8A5A07C89DA. The forced target_stakes route won in 533 accepted actions after switching to reserve stakes earlier in a drawdown.
- [x] Reduce Web Crystal Ball advice work on repeated room updates. Reuse the room geometry, read the rendered game state, and build hidden travel data only when the decision needs it.
- [x] Bring cold and concurrent-QA Web Crystal Ball advice under 2 ms. The release Web export measured 0.8–1.5 ms across fresh ordinary and First Night starts, portrait reveal, and map opening while the headless suite ran. Simulated 2× browser CPU throttling still exceeds 2 ms.

- [x] Use the in-game object info card and action button for Dive Bar menu fixtures.
- [x] Fit the whole Dive Bar on the main menu and keep fixture focus in place.
- [x] Bring the in-game Bar's mouse interactions and fixture focus to the main menu.
- [x] Stage the main menu in Luke's live Dive Bar. Put the existing destinations on fixtures in the room.
- [x] Verify the Dive Bar main menu on Windows. Clicked through Run Setup, saved and continued a run, and passed the no-pointer animation check.
- [x] Replace the persistent menu plates with clickable bar fixtures and an illuminated Start Run entrance at left center. Verified clicking the entrance and setup ledger, saved-run continuation, and ambient motion.
- [x] Enlarge the entrance and logo, remove the footer disclaimer, and add side previews that lead to off-screen bar fixtures.
- [x] Let players open and play the existing solo pool practice directly from the lobby's felt table.

- [x] Bring Luke's Dive Bar and pool to main. Add the Art TEST item icons under Settings > Developer, off by default.

- [x] Audit map navigation and reuse destination controls and cutaway render targets during camera motion.

- [x] Verified the new map navigation in rendered Windows and Chromium builds at 1280px and 860px wide. Panned and zoomed, clicked a route, dragged from a venue pin, switched destinations, restored the browsing camera, then completed the 3D ride and arrival.

- [x] Reduce city rendering and travel preparation work while preserving geometry, lighting, antialiasing, and the map effects.

- [x] Restore sustained city-map pacing under 4× Chromium CPU stress by batching the original geometry, skipping the covered room foreground, reusing venue masks, and preparing travel before playback.

- [x] Keep street batches intact during venue cutaways, reuse the travel map snapshot when selecting a stop, and preallocate the 4× antialiased ride view.

- [ ] Qualify the Web city at a 33 ms maximum with 4× Chromium CPU throttling. On the 1280×720 Back Alley run, the baseline maxima were 54.1 ms for overview pan, 49.5 ms for inspected pan, 41.7 ms for inspected orbit, and 125.8 ms for the 3D ride. The previous candidate moved the travel autosave before playback, reused route and cutaway resources, passed both exported map flows, and measured a 32.97 ms worst ride frame over 183 frames. With the patch on top of `259fedf7d`, the Web export, no-input animation check, and all 18 test groups passed. The last three test groups ran separately after the first invocation reached its time limit. The patch landed with performance qualification still open. Repeat the 4× benchmark on an idle host, including overview and inspected pans, the first visit to the Motel, a switch to the Bar and back, and the complete ride.

- [ ] Qualify the city map at 30 fps on a physical integrated GPU. This development PC exposes only an RTX 4070 Ti.
  1. Open the immutable NEXT Web build at `/p/beat-the-house/play/dev/<merge-sha>/` in current Chrome or Edge on the integrated-GPU PC. Set the game to 1280×720 at 100% browser and display scale. In `chrome://gpu`, confirm that WebGL 2 is hardware-accelerated and the renderer is the integrated GPU. Keep the shipped 4× antialiasing and normal motion settings.
  2. Start a Back Alley run with seed `STANDARD-TRAVEL-back_alley-2`. In undocked DevTools, open Performance, set CPU and network to No throttling, and record with screenshots off.
  3. Open the map. Record 5 seconds each of idle and continuous left-drag panning in both directions. Use Destinations to inspect the Motel, switch to the Bar, and return to the Motel. Pan and right-drag around the outline, then zoom in and back out. Record the full 3D ride to the Motel and the arrival. On subsequent trips, take a route that quotes a bus and check the trains, neon, and cutaways by day and by night.
  4. In the Frames track, record median, p95, maximum and the count above 33 ms for each phase. Save the trace with the build SHA, browser version, GPU model and renderer, and the time of the worst frame.

- [x] Restrict the city cutaway to the visible silhouette of the selected venue.

- [x] Keep the city camera at the chosen angle and fade only obstructions in front of the selected stop.

- [x] Reduce city frame spikes by batching street scenery, accelerating building reveals and cropping the venue outline.

- [x] Batch city map materials at import while preserving building detail, animated travel and venue visibility.

- [x] Move both seeded gas station forecourts one block west and reconnect their travel routes.

- [x] Make the 3D Web game start reliably and restore a saved run after refreshing the same tab.

- [x] Qualify the 3D-capable Web export template for the playable city. Verified the modeled city, route selection and travel to Sal's Pawn Shop in WebGL 2.

- [x] Keep route switches at a readable zoom and restore a site-ready HTML map that follows the game's city.

- [x] Build the Back Alley inside a dense block and spread travel stops across separate street frontages.

- [x] Frame the whole selected trip and outline the destination in its original colors.

- [x] Anchor travel details above the selected venue, frame its model closely, and refine the map controls.

- [x] Remove unnecessary driving on travel routes, including the Back Alley bus to either bar address.

- [x] Restore the closer travel-map scale and keep the unfinished bridge ends outside the camera.

- [x] Make travel routes prominent across zoom levels and clearly identify the player and reachable stops.

- [x] Cool daytime streets and shadows and give the city ground textures appropriate to its use.

- [x] Tie the city palette to the run clock at every zoom level, including travel through dawn and dusk.

- [x] Give the city overview a midnight-blue and violet palette with bright neon accents.

- [x] Vary outer-district building silhouettes and separate repeating designs across neighboring blocks.

- [x] Show reachable street routes in amber, highlight the selected trip in blue, and correct GPS detours.

- [x] Stabilize building and road detail while dragging the zoomed-out city map.

- [x] Build out the neighborhoods and working harbor surrounding the playable city.

- [x] Fit all revealed stops, including the motel, on map entry and make room for their buildings and markers at the city edges.

- [x] Frame the selected building from entrance to roof and subdue inactive storefronts in the city overview.

- [x] Stabilize the city camera, contain the view within the survey, simplify distant detail and reveal destination buildings.

- [x] Show city labels only for the selected stop and its route. Give lookalike venue pins distinct silhouettes.

- [x] Integrate the surveyed 3D city into run travel. Show the quoted street route with a pulsing neon core, a faint glow behind buildings and one handoff to the venue arrival.

- [x] Route the heist’s gold and Rourke’s chip payout cues through their registered sound profiles.
- [x] Play Rourke’s chip reveal before the recap after a successful showdown without a Home keepsake selection.
- [x] Play Linda’s Gold Players Card reveal before the recap when the run has no Home keepsake selection.
- [x] Let Night Bus winners choose a keepsake after Rourke’s chips or Linda’s Gold Players Card reveal, then open the recap.

## Content packages

- [ ] Recover C01's original captures, art inputs, audio, and game revision to verify a fresh media render. See [C01 source notes](branding/content-packages/c01-ticket-shelf/SOURCES.md).

## End-of-run map

- [x] Show the venue artwork on each visited stop in the route replay and keep the stop number selectable in both map sizes.

## Home pawn shop

- [x] Keep the original narrow Lucky Road cabinet dimensions with the larger two-row stock bubbles.
- [x] Restore the original Lucky Road cabinet and rearrange the eleven stock bubbles behind its glass.
- [x] Stock one pack or bundle per sealed vending bay in practice mode.
- [x] Keep bulk vending controls below the ticket artwork and show focus on pickup and cashout controls.
- [x] Match the Lucky Road floor kiosk to its product gallery and carry the purchased ticket or wrapper from its own bay to the tray.

- [x] Give both ticket cabinets a wide illustrated display and have Vince leave the last loose ticket for a player waiting behind him.
- [x] Use the vendor tabletop for Sal’s weekly trades. Stock both vending cabinets with loose tickets, three collectible packs and a rotating bundle, and pay winners at the machine.

## Room labels

- [x] Compare room actions using live funds, Heat, equipment, open objectives and scouted routes. Show up to two distinct useful options in the existing room labels.

- [x] Choose the ambient room label from carried gear, payable winners and available run objectives.

## Environment test mode

- [x] Start a real run at Rourke’s first hand with $100 cash or at Linda’s Cage with the Gold Players Card review ready.

- [x] Browse destination photos on the platform board and choose a scenario to see its arrival area.

- [x] Keep room names, focus and selected cards in the same visual style. Show the way out and an example of use and inspection before the player selects anything.
- [x] Five blind agent players picked up the bag, placed it and left the House on NEXT. None confidently identified an inspect-only object or predicted the Night Bus Terminal. All five had to back out of the Storage Spot close-up to find the exit again.

- [x] Choose a venue directly from the station postcard rack, adjust the trip at the counter and board the waiting bus.
- [x] Browse the terminal departures board, print a trip ticket and board the Night Bus at the curb.
- [x] Browse the environment catalog from the Night Bus and keep the selected trip when leaving practice.
- [x] Keep established characters at their positions when a room refreshes. Animate the doorway walk only for actual arrivals and departures.

- [x] Give practice players enough crew reputation to enter the Punchline’s Crew Back Room through the Hidden Casino.
- [x] Make the Leave hotspot reopen the environment selector even in rooms with no street destinations.

## Scratch tickets, the Punchline Swap Table, and the home Ticket Shelf

- [x] Advance through sealed stock and pulls from one bottom-right Next button, with 2x immediately to its left.

- [x] Refine and approve the twelve illustrated collector wrapper designs for NEXT.

- [x] Match the twelve Alternate tickets to the four wrapper artworks in each set.

- [x] Soften wrapper contacts, land a fast reveal once, and let the foil or prize cue finish before the return cue plays.

- [x] Replace the three color editions with Normal (80%), Alternate (15%), and stamped First Edition (5%) across Roadside Lottery, Neon Nights, and Sunday Edition.
- [x] Verify the final title and stamp placements in a rendered print sheet and pass the Godot suite and no-pointer animation check.

- [x] Keep Vince’s purchase offers within the player’s cash and let a short buyer offer their entire bankroll once per item each set.

- [x] Slide the bundle sleeve aside, flip it, and automatically reveal the collectible in the pocket on its back. Add a bottom-right **2×** toggle for opening playback.

- [x] Give bundle packs a hidden 1-in-15 all-foil draw and reveal the collectible from its envelope on the mat.

- [x] Keep the binder cover, pages, and pocket contents opaque as they turn around the rings.
- [x] Return to the scratch mat after filing and animate the master binder opening and closing.
- [x] File a held home ticket directly into its matching master binder pocket and show the insertion.
- [x] Restore the animated scratch hand and bring a chosen print forward from overlapping rows.
- [x] Keep stored prints and wrappers off the home mat until picked up. Open owned boxes in crowded hands and group playable copies in rows of up to ten.

- [x] Let owned packs open on a full Ticket Shelf. Zoom in to tear a pack and pull back for sleeves, lids and their contents.

- [x] Sort scratched home tickets into master sets or discard them. Show unknown, seen, scratched and unscratched pockets and allow an untouched copy to replace a scratched one.
- [x] Use the wallet and home shelf scratch mats for every pack, bundle, and booster opening. Match foil and scratch sounds to the gesture and the return cue to the recorded purchase price.

- [x] Give each home its own ticket shelf mount. Scratch an exposed pack pull immediately and bring the next untouched ticket to the mat after filing.

- [x] Give the five pack-exclusive scratch games their own reveal symbols, prize keys and play-field artwork.

- [x] Illustrate the five pack-exclusive ticket faces on reusable lottery forms. Carry the house counter mark across tickets and packaging, and keep names, inks and motifs editable.

- [x] On Continue, clear fully revealed blanks and stale copies from the wallet. Show the prize on unpaid winners at Vince’s table.

- [x] Label the trade pile’s sale slip with the item count and Vince’s total. Confirm the entire pile in one sale through his conversation.

- [x] Show each five Heat gained in line with an amber pulse on the vending cabinet and Heat meter.
- [x] Reload scratch tickets from the cabinet’s internal cassette and show queue Heat through its security camera and alarm.
- [x] Use the ticket machine on the casino floor, with its queue, tray and service controls on the cabinet.
- [x] Clear finished blanks and cashed tickets from the run wallet. Keep unpaid winners available to Vince.

- [x] Let players peek and reseal packs, slip the sleeve off bundles, and get idle opening hints on larger scratch-mat boxes.
- [x] Mix the Roadside opening against the Gas Station Casino theme. Compare common, single-foil, and double-foil seams, and hear each printed foil when its face appears. Repeated contacts cycle through three material takes.
- [x] Replace the hollow impacts with card and wrapper foley. Sound a high call for a standout pull and a separate return cue for ahead, even, or behind the package cost. Keep the original price through nested packs and replace each scratched print's quote with its revealed prize.
- [x] Restore the paper recordings' midrange on the scratch mat at matched level, from the foil tear and scratch through the sleeve, seal, and lid.

- [x] Explain Vince’s restock trip on his chair, show when each wrapper first loses sealed resale, and show how the actual inbound fare affects a trade’s break-even price.

- [x] Add a Developer setting to place a sealed booster box from any ticket collection on the home shelf.

- [x] Put Vince’s live offer beside each ticket and container in the open wallet. Mark unavailable bids and keep the whole pocket selectable.
- [x] Fit a CRT beside Vince’s table that follows the selected item and shows market prices from run start to now. Show title history before an individual print appears on both the table CRT and the crew monitors. Keep the last inspected item’s graph while browsing.
- [x] Keep Vince’s CRT in its upper-left table position and fully lit while the enlarged item and offer controls fit around it.
- [x] Show the last six game hours of the global market on Vince’s CRT, with equal weight for loose tickets, packs, bundles and booster boxes.
- [x] Show all four format charts on the crew monitors and their signed contributions to the global move over the displayed window.
- [x] Click Vince’s TV to return to the market index while inspecting an item or browsing the table.
- [x] Price tickets and sealed stock using independent set, packaging and collector premiums. Show the global, set and premium indexes in the crew room.
- [x] Add a shared 2% premium per elapsed game day and let booster boxes absorb ordinary price swings around their appreciating opening value.
- [x] Give the market 45–90-minute buying and selling programs with varying strength, independent set movement, and typically profitable week-long holds at Vince’s posted prices.
- [x] Show rising and falling price candles with a smooth four-candle trend line on Vince’s CRT and the Punchline crew monitors.
- [x] Keep booster boxes, two-pack bundles, packs, and loose tickets at their physical sizes relative to one another on Vince’s table and in inspection.
- [x] Carry those proportions onto the scratch mat as packs come out of cartons and bundles, tickets slide out of packs, and pulls move into the hand.
- [x] Use the same proportions on the home ticket shelf and let players bring a selected pack closer to read the wrapper.
- [x] Stack the full home stockpile on the shelf. Select individual cartons, bundles and packs by their exposed wrappers or the stock list.
- [x] Stack booster boxes together, stand bundles side by side, and pile loose packs flat. Label each occupied group and leave the rest of the plank clear.
- [x] Show the new-print popup on a first purchase or pack pull. Browsing Vince’s table quietly reveals the binder outline.

- [x] Display six prints in the home frame. Store loose copies in the ticket box and browse individually placed packs, bundles and booster boxes on the shelf below.

- [x] Show the discovery slip with the same top-level control used by the HUD so the Web build can load the ticket desk.

- [x] Show a set’s standard and foil editions together and fit the full ticket shelf in one gallery. Keep discovery slips brief and clip wrapper reflections to the printed artwork.

- [x] Hang prints in the walnut wall frame and file each series in its illustrated master binder. Both displays animate the physical copy and respect Reduce Motion.

- [x] Give each scratch set and ink edition its own illustrated carton and bundle. Keep foil reflections valid as packs shrink into their slots.
- [x] Finish the Punchline After Hours packaging and linoleum counter. Give each moving piece a replaceable print plate and document its registration.

[Implementation plan (PDF)](docs/plans/scratch-ticket-implementation-plan.pdf)

Buy a ticket, then decide what the paper is worth to you. Scratch for a prize,
sell it untouched at the Punchline, or bring the exact copy home to frame.

![Gameplay loop from a vending machine or pack through scratching, trading, framing, and packing for another run](docs/plans/scratch-ticket-gameplay-loop.png)

### December 6 scratch audit

- [x] Continue an older sealed offer through Vince’s conversation. Recover the opening bid from the saved minute and settle an accepted counter once.
- [x] Give each new child pack a stable identity when its parent opens. Opening the same saved booster at home or in a run yields matching ticket IDs, serials, finishes and parent records. Existing minted tickets keep their numbers.
- [x] Save the broken seal before showing a private finish. Canceling before exposure keeps the sealed bid. After exposure the player can finish opening later, and both Vince and Sal refuse sealed resale across reloads.
- [x] Label the bulk review page “Trade pile” and identify the purse’s destination on each page.
- [x] Pin the version-two title and finish algorithm for issued packs. Check a fixed pair of tickets alongside the older roll rules.
- [x] Measure cash paid and received on six standard-run table visits across five seeds. Three pack resales netted −$9, −$25 and −$12 after the inbound fare. A negotiated bundle bought for $35 and sold for $55 netted $10 after fare. Two visits found no purchase and cost $16 in fares. The four trades gained $2 before travel and all six visits cost $54 in fares.

### How it plays

- [x] Foil prints have double market value and double winning scratch prizes. The Collector can request an untouched foil from a named series. Discovering or inspecting a new print variant adds its outline to the home master binder.
- [x] File four titles of the same edition and finish to earn 8 gold for a standard page or 22 gold for a foil page. Filed copies use binder space. Removing them keeps the page reward claimed.

- **Scratch at home.** Rub a saved print on the mat, then talk to Sal at the pawn shop. Prizes through $5,000 pay 1 gold per $25, rounded up. A $15,000 Hold’em royal flush pays 250 gold and the $100,000 Golden Vault jackpot pays the maximum of 500. You can also pack an unpaid winner for cash on a later run. Each physical copy pays once and can still be framed.

- [x] Keep the last scratch available to retry after a failed save. Honor Sal's paid stamp if Continue resumes an interrupted ticket checkout.

- [x] Give table items a clear ask or bid, identify possible pack pulls and total contents, and mark each opening grip on the wrapper. Vince explains where purchases go and when his orders reopen.
- [x] Newly issued packs roll title and foil independently. Sealed prices account for the collection’s foil premium, and players can negotiate sealed sales as well as purchases.

- [x] Open a wrapper in its inspected position beside its information slip. The hand, opened contents, and focused prints move between their places on the same felt.

- [x] Vince quotes the prize total, his $5 fee per winning ticket and the cash due before redeeming at the stand. Paid tickets stay in the wallet.
- [x] The scratch mat keeps one playfield size across the hand, scratching, filing and pack opening as its footer actions change.

- [x] Buying a ticket or sealed product from Vince closes the conversation and returns control to the table as soon as the deal settles.

- **At the machine**, show the edition on the slot and the serial on the dispensed ticket. Start with 2-fer and Lucky 7s. The next ticket on a roll has the next serial.
- **At the Punchline**, put a Swap Table by the bar on the public Comedy Club floor. Vince sits behind a glass case of premium tickets and sealed boxes. Turn the binder pages for cheaper singles. Roughly one binder in ten hides a double-struck foil at a regular sticker price. Select a print and speak to Vince to haggle over a purchase or sale. The room camera zooms to the case and binder at their spot on the floor. Lift a print or sealed box to inspect its price and attributes, then choose Talk to Vince to buy, sell, or negotiate. His empty chair is visible from the floor and up close during a gas-station buying trip. A gambler buys the popular title. A collector posts a request one 30-minute set ahead and buys one matching copy. Show the last sale and the cash offered for the player's copy. Pick a favorite title each run. A public win draws buyers for one set. When Vince lists a stack, bids for that title fall.
- **Opening or selling** is a real choice. A $5 Lucky 7s pays $20.20 on average at neutral luck, and 51% pay zero. Try a $12 ordinary bid and a $26 collector bid for Blue #017. Shops pay face value for untouched tickets. The inventory mat opens to a fanned hand. Pick a print to scratch it, or use **Show hand** to switch with the foil progress saved. Finishing a print files it and returns to the hand. The first scratch ends sealed resale. The printed prize belongs to whoever holds the ticket and pays once.
- **At home**, add a Ticket Shelf beside the Bag Shelf. On the victory summary, let the player select tickets to bring home. The shelf lets them inspect their copies, frame six favorites, and pack a copy for a later run using the usual carry rules. Keep its title, collection, edition, serial, source, scratch progress, and redemption status. A redeemed winner can be displayed with its prize stamped **Paid**. Collection discoveries survive a sale. Proposed loss rule: a bust grants no newly found tickets and returns previously packed copies still held in their latest state.

### Wait in line at the machine

- Opening the cabinet joins its line and focuses the view on the machine with a slight zoom and an occasional one-pixel tremor. Keep the controls and HUD steady. Reduce Motion uses a steady close-up. Show **First in line** or **Behind Vince** and a **Leave line** button.
- **Player first.** Vince takes the spot behind you and waits without confronting you. When stock lands, you get first choice of the tickets and quantity. Keep your place through dispensing and pickup. Vince can buy what is left once you leave the line. Walking away gives up your spot.
- **Vince first.** The only machine action is **Wait behind Vince** while he has the front. Waiting uses the same view and Heat rate. Let him run each ticket through the player's full lift, dispense, and tray pickup sequence. Each collected copy goes into his resale stock. Proposed departure delay is two seconds after the last pickup, or after he finds the machine empty. Anyone waiting behind him moves to the front automatically, even if the machine is now empty.
- Charge **one point of local Heat per full second of active waiting** in either position and during checkout. Stepping back or opening the scratch mat releases the spot and stops the charge. Pause with the game. Carry fractional wait time across brief exits and reloads so tapping the button cannot erase the cost. At today's clock speed a full three-hour restock cycle takes 120 real seconds. Knowing when to join can save most of that Heat.
- **Restock tell.** When stock actually lands, light the affected slot and leave a readable **Restocked · +2 Lucky 7s** notice on the cabinet. A player behind Vince sees the same delivery and the count falling as he buys. A scheduled check that adds zero tickets leaves the sold-out state intact.
- **Remember the time.** Witnessing a delivery or hearing the exact schedule from an informed Vince adds a ticket-and-clock icon beside Debt in the top run details. Show the next known time there and the machine name on inspection, for example **Gas Station · Next restock window 8:40 PM**. If several schedules are known, lead with the soonest and list the others on inspection. Keep learned times through travel and reload, roll them forward on the machine's existing three-hour schedule, and clear them for a new run. An empty slot or vague tip reveals no time.

### Bags, packs, and boxes

- [x] Rip a foil pack across its top seal from either corner by mouse, touch or keyboard. A narrow slit leaks light based on its rolled foil finishes. Slip the printed band off either end of a bundle. Peel the booster’s gold seal, then lift its lid. Both tickets slide out of a fully torn foil pack. Grant the contents when the player finishes the gesture.

- [x] Carry foil finishes from the opening to the hand, vendor table, scratch mat and framed display. Give variant wrappers their own reflection and preserve the foil guarantee on the sealed pack.

- [x] Redesign pack, bundle, and booster openings with [reusable opening profiles](docs/design/scratch_openings.md), individual reveals, and a selectable contents sheet.

- [x] Fix missed clicks and taps at the case, binder, wallet and scratch hand. Support selecting a hand item by its attribute card and backing out of each table interaction.

- [x] Show the printed prize and slide the finished ticket into Wins or Duds before reopening the hand. Hover or focus a hand item to spread its neighbors and read its attributes.
- [x] Show all three sealed collections together under glass, with paper dividers and fixed places. On a return to a full case, Vince can sleeve one featured print for a new arrival worth at least 25% more.
- [x] Stage untouched wallet tickets and sealed items in a trade pile. Vince offers 95% of his combined regular bids, rounded to whole dollars. The entire pile changes hands on acceptance.
- [x] Unsold items keep their slots between Vince’s trips. On returning from the gas machine he places stock into empty slots, with each item available after placement.
- [x] Focused tickets use the room’s selection frame and information card. Press the felt to return to the hand, or the table outside an inspected ticket to put it back.
- [x] Roadside Lottery, Neon Nights, and Sunday Edition each have four exclusive titles and come in packs, bundles, and booster boxes.

| Sealed product | What opening it gives you |
| --- | --- |
| Item bag | One collection item with its existing rolled attributes. |
| Ticket pack | Two different untouched tickets from the four titles in the printed collection. |
| Pack bundle | Two sealed packs and one collection item with rolled attributes. |
| Booster box | Four sealed packs and one collection item with rolled attributes. One pack includes a foil print. The foil changes collector demand and uses the ordinary prize odds. |

Offer packs alongside bags in the existing victory reward choice. Weight bundles
and boxes toward rarer reward tiers. Add limited sealed stock at Sal's for gold
and a gold quote for selling unopened products. The scratch mat shows the
edition and advertised contents on a printed slip. Open a bundle or booster on
the mat in a run or at home to reveal its item and sealed packs.
Sell a pack sealed or open it on the mat to scratch its two tickets. The Bag
Shelf uses the same opening animation as the mat. Show the edition, pack count,
and guarantees before opening. Punchline trades use run cash.

### Implementation

- [x] **Tickets and trading.** Each physical copy has an edition, serial, source and fixed prize. The Punchline Swap Table has three buyers, limited orders, resale stock and last-sale prices.
- [x] **Seven monitors.** Each title has 15-minute price candles, volume, a four-candle moving average and actual sale markers. Choose an issued copy for its history. Broad buying and selling move all seven markets, while winners and dealer inventory affect the individual title. Vince watches the same prices and can mark up a ticket that rises 30% during bargaining. Scratching closes its sealed market.
- [x] **The machine line.** Queue order, fractional Heat, active dispensing and learned schedules survive saving. A real delivery lights the affected slot and posts its title and quantity.
- [x] **The home Ticket Shelf.** Choose copies on victory, frame six and pack individual tickets into normal carry slots. A bust returns surviving borrowed copies. The starter shelf holds 12 tickets and grows with housing storage.
- [x] **Sealed rewards.** Victory rewards and Sal’s stock share the Bag Shelf. Foil packs tear, bundle bands peel away, and booster lids lift. The contents stay on the felt until the player chooses a print, inspects a sealed pack, or returns to their hand. Packs contain two different tickets, bundles add two packs and a rolled item, and booster boxes add four packs and a rolled item with a guaranteed foil among the tickets.

[Full ticket journey check](tests/scratch_ticket_depth_check.gd) · [Seven-monitor check](tests/ticket_market_monitors_check.gd)

- [x] Audited the original price and custody rules. Home Start Run carries the actual loadout. Sealed containers can travel to the Punchline, and the discovery album survives sales and retirement. The offline catalog has 162 draft definitions. [Economy audit and Steam handoff](docs/reports/collectible-economy-audit.md) · [Cross-run and pricing checks](tests/collectible_economy_check.gd)
- [x] Balanced queue timing, scratching, Punchline bids and next-run carry across nine complete runs. [Playtest results](docs/reports/scratch-ticket-balance-playtest.md)
- [ ] Before enabling Steam inventory, validate the private App ID catalog, authoritative grant and exchange operations, listing eligibility, and ownership reconciliation across devices. The audit defines acceptance cases.


The only task list for this project. Erik owns it.

Phase: refinement. The game is close to feature-complete. Work improves
existing features, tests and docs. A new feature starts only when Erik moves
it into Now.

## Rules (keep this file small)

1. One item = one line, two at most. Say what the player sees or gets, not how
   to test it. No IDs, SHAs, dates, links to reports, or status words.
2. Section caps: Now 5, Bugs 15, Decide 8, Later 25. If a section is full,
   something must be finished, merged or dropped before adding.
3. A bug needs a way to see it in the game. No "verify", "qualify",
   "reconcile" or "more coverage" items. If it can't be seen, it isn't a bug.
4. Finished items are deleted, not checked off. The commit message and
   CHANGELOG.md are the record.
5. Only Erik moves items into Now or out of Decide. Workers may add to Bugs
   and Later within the caps, and must say so in their summary.
6. Plans longer than two lines go in a commit message or a pull request,
   never in a new file.

## Now

- Check the 16 unreviewed room briefs in the artist package, then send it to
  the artist.

## Bugs

## Decide (Erik)

- Item review: what every item should do, including new effects for Lucky
  Penny and Ledger Pencil and whether Bumper Battery's unused boost stays.
- The Whale Game and the full Crew trust climb: bring them back? The Whale
  Game has never been finished in normal play.
- The Count is longer than planned (389 actions vs a 150-350 target): trim?
- Scenario polish: what should it cover?
- Layered room-art system on the art branch: merge it when the new art arrives?

## Rourke Showdown

- [x] Show the fixed bet, chip payouts, and the full wager for Double on the felt.

- [x] Present the walk, search, interrogation, blackjack tells, and ending receipt using the live showdown state.
- [ ] Playtest [the encounter presentation](docs/design/grand_casino_endgame_design.md#encounter-presentation) with a first-time player on a narrow touch screen and with reduced motion and muted audio.

## Later

- Shorten the pause after Skip Tutorial while a new Apartment run loads on the web.
- Clear the browser console error when the Crystal Ball changes its tip and plays the chirp.

- [x] Crystal Ball as a very rare end-game drop. Linda has a seeded 1-in-1,000 chance to award a replacement with Silver.

- Make the travel and Continue test exit reliably so it can catch save and arrival regressions.
- Have five first-time players try the House exit, inspect-only object and bag placement with the default room guides.
- Recover the original Ticket Shelf capture revision, takes and final audio renders before making a new cut of that post.
- Bring the remaining Windows return-trip spikes under about 50 ms. Verify Compatibility startup on lower-end GPU hardware.
- Reduce the remaining first visible city draw and travel presentation spikes in the pinned single-thread Web export.
- Smooth out the remaining Windows pauses when the Craps dice are thrown and the payout appears.
- Finish Linda's final tier on Gold Card solver routes that still stall with smaller recovery wagers.
- Clear artwork, city data, sound and trailer rights for sale and promotion. Disclose generated assets and
  simulated gambling in the Steam survey and confirm age ratings and territories.
- Prepare Steam capsules, library art, five different 1080p gameplay screenshots and a current gameplay trailer.
- Play the Windows and Web release builds for 15 minutes each. On a clean Steam install, try a paid trip,
  Underground and Gold Blackjack, Coin Pusher, Home rewards, Save and Continue, and an older save.
- Voice and copy pass on all 0.6 text (Erik, by hand).
- Daily Challenge leaderboard, in the game only.
- Heist plans C "The Jackpot Job" and D "Lights Out" are designed but not
  built. Long-term goal: one heist per Crew member.
- Grand Casino "High-Limit Invitational" scenario is designed but not built.
- Scenario characters snap between spots instead of walking (45 scenarios,
  plus the Delta Queen captain, guard and wedding party).
- New room art for all 20 rooms (artist), then the 12 travel doorways.
- Finish the room placement pass after the new art (19 of 75 layouts saved).
- More object spots per room.
- Cross-system balance review before any item change ships.
- Play a run on a real phone in landscape to check touch selection and the new
  inventory icons.
- Act 2: the hand-off from Act 1 is saved at victory; nothing else exists.

## Not now

- Android and iOS builds (need signing accounts).
- Steam inventory, online leaderboards and achievements.
- Trailer and devlog.
- Not wanted for now: controls page or rebinding, rebet in more games, faster
  tables, more save slots, translations, collection sorting.
