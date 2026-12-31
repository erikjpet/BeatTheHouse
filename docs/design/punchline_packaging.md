# Punchline packaging print guide

The same print plates appear at Vince’s table, in the hand, on the scratch counter and during opening. Replace the image in place, keep its filename and canvas, and let Godot reimport. The art index is [after_hours_art.tres](../../data/scratch_openings/after_hours_art.tres). It can also point to alternate files from the Inspector. Opening gestures, timing, collation and save data live outside the print set.

All paths below are relative to [assets/art/scratch_tickets](../../assets/art/scratch_tickets/). Dimensions are width × height in pixels. Export opaque plates in sRGB. Export cutouts with straight alpha, clean antialiased edges and the listed transparent margins. Paint the print front-on. The renderer supplies the box perspective, interior occlusion, contact shadows and moving foil reflection. For Roadside prints, keep the lettering from the [editable wordmark](../../branding/punchline-roadside-lottery.svg).

## Illustrated sets and print editions

| Set | Normal and First Edition | Alternate | Original (older stock) | Ivory artwork on Alternate tickets |
| --- | --- | --- | --- | --- |
| Roadside Lottery | Vinyl and sax player | Brass saxophone | Stage microphone | Highway cruiser on Mile Marker |
| Neon Nights | Motor-lodge star | Cocktail glass | Moonlit marquee | Jukebox on Neon Sevens |
| Sunday Edition | Rotary press | Crossword and pencil | Weekend broadsheet | Twin-reel projector on Double Feature |

The art index registers the historical `blue` plate folders for Normal and First Edition, and `copper` for Alternate. Roadside uses the top-level files in the tables below for Normal and First Edition. The [set folders](../../assets/art/scratch_tickets/sets/) hold `lid.webp` (704 × 480, opaque), `sleeve.webp` (640 × 567, straight alpha), `inner.webp` and `single.webp` (330 × 592, straight alpha). All issues share the same cutting dies, seal, side wraps and unprinted lining. The sleeve clip, foil crimps and edition slips occupy the positions below.

The art index maps each issue to its four textures in `print.tres`. In the Inspector, set `lid_path` for the carton, `sleeve_path` for the bundle, `single_pack_path` for the red crimp and `inner_pack_path` for the ivory crimp. The game loads each image on first use. The game reads the print from the saved series and edition at the vendor, on the shelf, in the hand, and throughout opening. An unrecognized series uses Roadside and an unrecognized edition uses Original. Use the [Neon Nights tube lettering](../../branding/punchline-neon-nights.svg) and the [Sunday Edition masthead](../../branding/punchline-sunday-edition.svg) when reworking those sets. The latter uses the repository’s Young Serif typeface.

The Alternate wrappers borrow their dark stock, accent ink, and ruled lower print strip from Lucky 7s, Last Call, and Crossword Corner.

The saved name `Ivory` means First Edition. These packs use the Normal plates with the First Edition slip. The default print run covers the nine registered designs across the three sets.

Run `python branding/scratch_prints/render_collector_packs.py` to reprint the carton lids, bundle sleeves, single packs, inner packs, and the Alternate and First Edition slips. Edit the artwork in `branding/scratch_prints/collector_illustrations.py` and the packaging lettering paths in `branding/scratch_prints/collector_lettering.py`. The foil and sleeve printers preserve the cutout alpha and leave room for the live edition slip. Select an individual design with an argument such as `neon/copper` or preview it with `--output-dir`.

To preview a historical design, select it explicitly with an argument such as `neon/ivory --output-dir <preview-folder>`. The printer reads the original sleeve clips, pack crimps and cutout alpha from the [Ivory templates](../../branding/scratch_prints/templates/). These templates stay outside game exports.

## Carton

| Texture | Canvas | Registration |
| --- | --- | --- |
| `carton_lid.webp` | 704 × 480, opaque | Edge-to-edge top print. Top edge is the rear hinge. Keep the lower-left area beneath the wordmark free for the edition. The four slip corners are approximately (163,300), (401,267), (396,316), (160,350). The collection badge extends left of the slip. |
| `carton_skirt.webp` | 1728 × 48, opaque | Continuous strip around the moving lid. Top row meets the lid print. |
| `carton_base.webp` | 1728 × 80, opaque | Continuous strip around the stationary carton. Top row meets the rim. |
| `booster_tab.webp` | 128 × 104, RGBA | A single centered red paper closure with about 2 transparent pixels around the torn edges. The top 31% adheres to the lid. The rest folds over the front. |
| `booster_liner.webp` | 512 × 320, opaque | Set `lining_path` for the lid and envelope. The paper is upright when the lid is open. Fill the canvas with quiet bookbinding paper. The model creates the recessed pastedown and lip. |
| `carton_insert.webp` | 256 × 256, opaque | Set `insert_path` for the tray. Use fine, unlettered paperboard stock. The renderer samples it across the dividers, pocket walls and pocket floors. Match the grain across the edges. |

Both wrap strips use the same unfolded layout, read left to right from outside the carton. The **front** occupies columns 0–511, **right** 512–863, **back** 864–1375 and **left** 1376–1727. Keep a few pixels of uninterrupted paper at each fold. Keep the red closure on its own plate so it peels away cleanly.

## Packs, sleeve and worktop

| Texture | Canvas | Registration |
| --- | --- | --- |
| `ticket_pack.webp` | 330 × 592, RGBA | Upright single with red crimps. Preserve the folded edges and transparent silhouette. The tear runs near row 63 and can curve between rows 40 and 88. Leave rows 268–343 in the central part of the face available for the edition slip. |
| `ticket_pack_inner.webp` | 330 × 592, RGBA | Upright inner pack with ivory crimps. Same tear track. Center the illustration above the lower edition slip around rows 425–500. This texture supplies the carton, the two packs in the sleeve, the extracted pack, the hand and the torn flap. |
| `bundle_sleeve.webp` | 640 × 567, RGBA | Registered cutout of the sleeve and its clip. The upper 124 rows are transparent. Packets lie behind the sleeve at (17,3) and (324,3), each in a 300 × 554 rectangle. Keep the two packets out of this texture. Leave room for the edition under the wordmark, at roughly x=118–352, y=393–450. |
| `lottery_mat.webp` | 1000 × 478, opaque | Use `counter_path` in the art index for the Scratch mat. One uninterrupted linoleum surface. Keep the center low contrast and put any wear near the edges. |
| `foil_inside.svg` | 300 × 44, transparent outside the printed band | Full-width security band with outlined lettering. A guaranteed pack displays it between about rows 500 and 545. Moving gold light is applied at runtime. |

**Edition and series overlays.** Only Alternate and First Edition have slips, on a shared 507 × 116 canvas. Normal and First Edition share packaging artwork. Alternate and older Original stock have their own artwork. The three collection SVGs (`roadside_seal.svg`, `neon_seal.svg`, `sunday_seal.svg`) are 240 × 64. When a slip is present, packaging samples the left emblem at roughly x=7–55, y=5–58. Reserve the slip area for the edition overprint. Print the collection name directly on each illustrated face.

## Scratch ticket faces

The [ticket plates](../../assets/art/scratch_tickets/layers/) supply the same full-bleed artwork to the hand, the vendor and the scratch mat. The seven machine titles use their existing `*_background_pro.png` files. Each pack-exclusive title has one replaceable opaque sRGB WebP.

| Set and visual treatment | Texture | Canvas | Registration |
| --- | --- | --- | --- |
| Roadside Lottery · night-bus transfer | `mile_marker.webp` | 1872 × 840 | Two-Fer |
| Roadside Lottery · forecourt meter | `pit_stop_gold.webp` | 1053 × 1494 | Tic Tac Gold |
| Neon Nights · Punchline marquee | `neon_sevens.webp` | 1053 × 1494 | Lucky 7s |
| Neon Nights · stage microphone | `last_call.webp` | 1872 × 840 | Two-Fer |
| Sunday Edition · two-reel listings cut | `double_feature.webp` | 1872 × 840 | Two-Fer |

Keep the canvas upright and use the matching template’s normalized `art_rect` and `shape` in [scratch_ticket_regions.json](../../data/games/scratch_ticket_regions.json) to position each printed well. Carry the illustration to the edge and keep the title, play instructions and payout legend clear of these wells. Leave the bottom center available for the result stamp. Godot supplies the silver coating, numbers, symbols, finish and validation stamp. Check an untouched ticket in the hand, scratch a stroke across a well on the mat, then inspect the revealed result at normal play size.

### House print system

The standalone Punchline prototypes are the packaging masters. Match their mastheads and edition inks. On the ticket, use a recognizable object from the game. The Roadside plates use a transfer’s punched ticks and road stripes. Neon uses a dark club stub, single-line tube lettering and a fan of stage light. Sunday uses a serif listings headline, a two-reel cut and a security rosette. The [B/H counter die](../../assets/art/scratch_tickets/counter_mark.svg) signs all twelve ticket faces and the end of every edition slip. Its clipped rule identifies the claim end.

Alternate tickets use complete opaque plates in `layers/alternate/<print-id>.webp`. Each plate shares its Normal counterpart’s canvas and registered scratch wells. Carry each set’s lettering, illustration and ink through the border, play field and claim strip. First Edition prints use the Normal face with the small `first_edition_stamp.svg` overprint.

Each set uses its four historical wrapper illustrations once across the four Alternate tickets. The assignments and illustration crops are defined in `branding/scratch_prints/alternate_pack_art.py`. The printer reads registered carton lids from the game and renders the three Ivory lids in memory from the original drawings. Each ticket uses its set’s masthead. The ticket edition still comes from the print-edition roll.

Rebuild the Alternate plates with `python branding/scratch_prints/render_alternate.py` using the same Pillow and resvg-py dependencies as the regular print tool.

Working from top to bottom, reserve the price and top prize, collection masthead, ticket title and object, play instruction, registered scratch windows, payout legend and validation stub. The seven machine illustrations already use this order. Keep the game’s prices, bonus conditions and payout values authoritative. The renderer draws the live claim stamp in the middle of the stub.

**Creating a print.** The [print catalog](../../data/games/scratch_print_catalog.json) contains the display names, stable IDs, set membership, four press inks, lettering treatment, source drawing and form number. Keep released IDs and numeric collection codes stable for existing saves. A ticket rename changes its catalog name and regenerated plate. A set rename also needs its masthead and any package plates bearing that name. Clear the optional masthead filename to typeset the set name directly on generated tickets. For a new ticket, copy an entry, give it a new ID and form number, select the gameplay die, and add its ID to the collection’s title list. Preserve existing title ordering and append new entries. Confirm binder and collation capacity before expanding a shipped set.

Draw a subject in a 320 × 160 front-facing SVG using the four swatches in the [editable motif folder](../../branding/scratch_prints/motifs/). The print program maps these to the collection inks. Select a motif and update the caption in the catalog. The available information layouts are matching symbols, tic-tac-toe and winning numbers. An artist can also paint directly over the exported WebP on the same die.

With Python, Pillow 10.3 and resvg-py 0.5 installed, run `python branding/scratch_prints/render.py mile_marker` from the project root. Omit the ID to regenerate all pack-exclusive plates. The program needs no system fonts. Use `--catalog <copy.json> --output-dir <preview-directory>` for a reversible proof. Godot loads the shipped WebP and JSON without the authoring tools.

### Printed reveals

Each pack print selects a transparent SVG with `reveal_sheet` in its catalog entry. Replace that file in [reveal_symbols](../../assets/art/scratch_tickets/reveal_symbols/) to change the artwork under the foil. The game fits each cell to its existing foil well without stretching. Use one horizontal row with equal-width cells, transparent gutters, outlined lettering and no external fonts. Keep the artwork centered in each cell.

| Die | SVG canvas | Cell order from left |
| --- | --- | --- |
| Matching pair (Mile Marker, Last Call, Double Feature) | 384 × 80, four 96 × 80 cells | Clover, bell, star, 2FER |
| Pit Stop Gold | 576 × 80, six 96 × 80 cells | Three WIN variants, MISS, bonus GOLD, bonus DUST |
| Neon Sevens | 418 × 56, eleven 38 × 56 cells | Digits 0 through 9, then a special seven for an exact 7. Keep the same baseline and advance for every numeral. |

Regenerate a matching-pair WebP after replacing its sheet. The compositor prints the same four dies beside their prizes, so the player can identify a match by shape. For a numbers ticket, the live amount occupies the bottom of each player lens. Keep that area dark and keep outcome-dependent ink off the static plate. Check the sealed, partly scratched and revealed ticket at play size before exporting.

## Check an edit in game

1. In a disposable checkout, save a copy of the plate being edited. One quick registration check is to substitute the 330 × 592 red single for the cobalt inner pack.
2. Inspect the closed sleeve, slide it partway, and lift a booster lid. The new pack print should appear in the sleeve and wells, then follow the same pack into the hand. A liner-only change should affect the raised lid while leaving the insert material intact.
3. Check the vendor thumbnail and the actual scratch menu before enlarging the art. Look for colored fringes around the clip, a second seal on the front wall, lettering under the clip, or a jump as a pack leaves its well.
4. Restore the original file and allow Godot to reimport before saving the final change. Use the [opening authoring guide](scratch_openings.md) for changes to the physical interaction.
