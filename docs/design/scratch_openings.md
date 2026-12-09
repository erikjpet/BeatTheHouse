# Authoring a scratch opening

The same Godot presenter opens a wrapper bought during a run or taken from the home Bag Shelf. Completing the foil tear, sleeve pull or lid lift grants and saves the contents. The reveal receives that result and uses its ticket copies, sealed child packs and collectible in their granted order. A sealed child stays sealed until the player opens that copy. Ticket payouts stay under the scratch coating. A full home Ticket Shelf can still receive the two prints inside a pack you already own. Bringing loose tickets home from a run uses the usual shelf capacity.

The scratch mat moves in on a single pack and leaves room for a bundle sleeve to slide off in either direction. The view widens as a booster lid rises. Packs, tickets and packaging shown together use the same physical measurements.

Each pack in a newly issued bundle independently has a 1-in-15 chance to contain two guaranteed foil prints. The sleeve, inner wrappers, partial tears and material sounds keep this draw hidden. Sealed quotes use the average odds. Opening the winning pack reveals its all-foil heading. Other bundle packs roll the usual 1-in-40 natural foil chance per ticket. The printed sleeve stays beside the two packs as they are laid out. The sleeve then turns over to show the collectible pocket fixed to its back. Tap the pocket or choose **Open flap** to lift the seal and pull the item out.

For texture sizes, transparent margins, wrap panels and the reversible print check, see the [Punchline packaging print guide](punchline_packaging.md).

## Add a presentation

1. For a new collection, register the set in `ScratchPackSeries.SETS`. Add its illustrated ink editions to the art index using the [packaging print guide](punchline_packaging.md). To change the opening presentation for one format, add an `opening_styles` entry such as `{"pack":"neon_pack"}`. Neon Nights is a working example.
2. For a new opening interaction, duplicate a resource in `data/scratch_openings/`. Set its wrapper texture, seam, pull entrance, timings, accent and sound cues. Foil packs open along the top crimp in either direction. Bundle sleeves and carton lids follow the seams in their artwork. Each entrance can be combined with any seam. Set `wrapper_finish` to choose matte, violet, pearl, gold or prism ink. Neon Nights uses violet and Sunday Edition uses pearl. A pack’s public `guaranteed_foil` flag adds a gold security band. Foil tickets have a separate prismatic print finish. Reduce Motion keeps a fixed reflection.
3. A product defaults to the profile with its catalog ID. To share another profile, set `opening_style` on the product definition. A collection override takes precedence. A missing profile uses the standard foil pack. New merchandise still needs its normal catalog, collation and inventory definitions.
4. For a new physical mechanism, add its option in `scratch_opening_profile.gd` and its UV cut in `scratch_wrapper_animation.gd`. Extend the pull entrance in `scratch_opening_stage.gd` when a new movement is needed. The presenter handles timing, input, nested items, compact layouts and completion.

The reveal reads the actual finish, misprint, guaranteed-foil flag and collectible tier. **Next pull** advances one item, **Reveal all** lays out the full contents, and **Reduce Motion** skips the moving pulls. For a bundle it shows the turned sleeve with its flap ready to open. Drag across a pack on the mat, or grab it directly from the hand or an opened carton. On a crowded touchscreen hand, grab the top crimp so the rest of the fan stays scrollable. A corner tear follows the curve of the stroke. Releasing before the midpoint folds the crimp closed and preserves sealed resale. Releasing from halfway onward marks the pack **Tampered with** and folds the crimp closed. Both gestures keep the contents in the pack. A fresh full-width pull opens it. Left or Right starts at the corresponding opposite corner, and Enter continues. Current bundle packs use the same pearl-blue reflection for every partial tear. On other packs, pearl-blue indicates standard prints, gold indicates one foil, and violet with teal indicates two foils. Ticket identities and prizes stay hidden until their respective reveals. Once the top crimp comes free, the wrapper slides down around the two awarded tickets. The tickets fan apart and settle into their reveal order. Pull the bundle sleeve toward either end. The paper flexes against the clip, slips free, and lets the two packets spread apart. The arrow keys also advance the sleeve. On a booster, peel the red paper seal upward, then grip the front rim and lift the lid on its rear hinge. After ten seconds without progress, a cue on the mat points out the red seal or the front edge. Up or Enter advances each step. Light at the booster rim indicates zero, one, or multiple foil tickets across the sealed child packs. Opening a bundle or lifting a carton lid ends sealed resale. The condition follows the copy home and into later runs. The player can put it down and finish opening it later. Holding a revealed pull keeps it on the mat for inspection.

## How the ticket market prices a pull

Every five game minutes, each set, wrapper format and collector attribute gets a new demand reading. Public wins and trades can also move a title between readings. The crew room shows six hours of these indexes. The global index gives every title equal weight, and each set index does the same within its set. A premium index at 120 means that attribute carries 20% more weight than at the opening.

A loose print starts with its title quote, including demand for its set. Ink and serial demand affect the individual copy. Foils start with a premium equal to the base print value, and misprints start with a 140% premium. Those premiums can rise or fall independently. A foil still doubles any winning scratch prize.

Tickets, packs, bundles and booster boxes gain a shared premium of two percentage points per 24 hours of run time. It accrues on five-minute market quotes. With demand held steady, a $100 opening valuation becomes $102 after one day and $110 after five. The global and set indexes include appreciation. The individual premium indexes continue to measure demand for their respective attributes.

A sealed wrapper uses the average quote of its possible titles and its published foil odds. Sealed stock starts with a 6% markup. Bundles add 4% and booster boxes add 9% on top of the value of their pack count, collectible tier and advertised guarantees. Pack, seal, format, ink and lot demand then move the quote. A falling set can therefore produce a flat or rising pack quote. Packs pulled from the same carton share its lot demand.

A booster box tracks its appreciating opening valuation more closely than loose packs. Ordinary changes in its contents and packaging have a small effect on its quote. An unusually deep selloff can still take it below opening. Continuing a save from before daily appreciation starts the premium at the next auction and preserves its earlier price history.

## Sound on the scratch mat

Players hear this mix when they open a pack, bundle or booster on the wallet or home shelf mat. The vending cabinet and the mat also play the recorded scratch texture as coating comes off. In a run, the return phrase compares the revealed paper's estimated dollar value with the recorded purchase price. At home, a purchase from Sal is priced in gold and its return resolves when the prizes are known. A package with no recorded price still gets its material and pull sounds.

Open the scratch mat from run inventory or select a sealed product on the home Ticket Shelf. Open an inner pack on the same mat and scratch a drawn ticket to hear the mix against the venue's regular music.

| Gesture | Sound and animation |
| --- | --- |
| Tear the pack | Give the first tooth a light tick. Tie the rip to new distance along the crimp and let speed shape its pitch and level. Fade the friction when the hand stops. At the last tooth, play a short release and leave about 70 ms before the tickets slide out. |
| Draw a print | Let the stock make a soft contact as each ticket reaches its reveal. One foil adds a quiet sheen to the moving seam. Two foils add a brighter texture. Give a foil face or a standout standard pull a clear high call. When several faces appear together, give the sheet one accent. |
| Slide the bundle | Follow the sleeve in either direction. Start with more friction while the sleeve covers both packs, thin it as the clip clears, and place the release at the moment the sleeve comes free. A partly slipped sleeve can pause in silence. |
| Open the booster | Let the upward drag stretch the adhesive. At detachment, stop the peel and sound the tab coming free. Wait for the next grip before sounding the paperboard hinge. Let the lid reach its stop with a soft contact. |
| Scratch the ticket | Drive the coin texture from the speed of the stroke and the amount of coating it actually removes. Crossing back over bare stock quiets the rub. Use a small fleck for a cleared region and keep a blank's finish restrained. |
| Hear the return | After the reveal, play a separate rising, level or falling phrase for the signed difference from the purchase price. An untouched print contributes its quote. Scratching takes that quote out while the prize is pending, then enters the revealed prize. A nested pack keeps its parent package's cost basis. |

For the paper mix, use the same recording and grain position for the bright fibers and a parallel 325–1,000 Hz band. Ease the added band's peaks, blend per gesture, then match the original RMS level. The approved tear carries about 12% of its energy from 350–800 Hz. Keep the pitch of the musical cues fixed. Shuffle the three contact takes without adjacent repeats and reserve small pitch and level changes for handling sounds. The reproducible render is in [the Roadside foley generator](../../branding/roadside_foley/render.py).

To check an edit in game, pause mid-tear, finish with one pull and rub from fresh coating onto cleared stock. Slide a bundle sleeve from either end. On a booster, pause after peeling the seal before lifting the lid. Compare the return phrase with the purchase and value shown on the mat.

## Presentation references

| Source | Design decision |
| --- | --- |
| [TCG Companion](https://tcgcompanion.app/packs/) | Its seal drag also has a button. On this mat each wrapper has a physical gesture and a keyboard equivalent. |
| [Pokémon TCG Pocket design interview](https://corporate.pokemon.co.jp/en/topics/detail/t-28/) and [Godpack simulator](https://godpack.gg/pack-simulator/) | Sound accompanies newly torn foil. The narrow seam gives a finish hint before the first ticket is dealt. |
| [PackDraw](https://intercom.help/packdraw/en/articles/11081826-normal-mode) | Its pack-by-pack sequence gives each result a distinct turn. Numbered pockets here show where each revealed item went. |
| [HypeDrop](https://www.hypedrop.com/blog/what-are-the-different-pvp-modes-on-hypedrop/) and [Skin.Club](https://skin.club/en/battles/new) | Their special reveals distinguish exceptional drops. Here a foil guarantee, double strike or collectible earns a physical inspection stamp. |
| [Card Pack Sim](https://cardpacksim.com/how-to-play) and [Hearthstone](https://news.blizzard.com/en-us/article/23999067/introducing-mass-pack-opening-the-new-way-to-open-your-pre-purchase-bundles) | Individual reveals and a full summary suit different viewing speeds. The player can advance, hold or go straight to the selectable contents sheet. |
| [Fanatics Live](https://support.fanatics.live/en_us/instant-rips-r1eGexUDzg) | Recording the pull before the reveal protects interrupted openings. Both game entry points pass the already-granted result to the animation. |
