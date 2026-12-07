# Punchline packaging print guide

The same print plates appear at Vince’s table, in the hand, on the scratch counter and during opening. Replace the image in place, keep its filename and canvas, and let Godot reimport. The art index is [after_hours_art.tres](../../data/scratch_openings/after_hours_art.tres). It can also point to alternate files from the Inspector. Opening gestures, timing, collation and save data live outside the print set.

All paths below are relative to [assets/art/scratch_tickets](../../assets/art/scratch_tickets/). Dimensions are width × height in pixels. Export opaque plates in sRGB. Export cutouts with straight alpha, clean antialiased edges and the listed transparent margins. Paint the print front-on. The renderer supplies the box perspective, interior occlusion, contact shadows and moving foil reflection. Keep the Roadside Lottery lettering from the [editable wordmark](../../branding/punchline-roadside-lottery.svg).

## Carton

| Texture | Canvas | Registration |
| --- | --- | --- |
| `carton_lid.webp` | 704 × 480, opaque | Edge-to-edge top print. Top edge is the rear hinge. Keep the lower-left area beneath the wordmark free for the edition. The four slip corners are approximately (163,300), (401,267), (396,316), (160,350). The collection badge extends left of the slip. |
| `carton_skirt.webp` | 1728 × 48, opaque | Continuous strip around the moving lid. Top row meets the lid print. |
| `carton_base.webp` | 1728 × 80, opaque | Continuous strip around the stationary carton. Top row meets the rim. |
| `booster_tab.webp` | 128 × 104, RGBA | A single centered red paper closure with about 2 transparent pixels around the torn edges. The top 31% adheres to the lid. The rest folds over the front. |
| `booster_liner.webp` | 512 × 320, opaque | Upright when the lid is open. Fill the canvas with quiet bookbinding paper. The model creates the recessed pastedown and lip. |
| `carton_insert.webp` | 256 × 256, opaque | Fine, unlettered paperboard stock. The renderer samples it across the dividers, pocket walls and pocket floors. Match the grain across the edges. |

Both wrap strips use the same unfolded layout, read left to right from outside the carton. The **front** occupies columns 0–511, **right** 512–863, **back** 864–1375 and **left** 1376–1727. Keep a few pixels of uninterrupted paper at each fold. Keep the red closure on its own plate so it peels away cleanly.

## Packs, sleeve and worktop

| Texture | Canvas | Registration |
| --- | --- | --- |
| `ticket_pack.webp` | 330 × 592, RGBA | Upright red single. Preserve the crimp, folded edges and transparent silhouette. The tear runs near row 63 and can curve between rows 40 and 88. Leave rows 268–343 in the central part of the face available for the edition slip. |
| `ticket_pack_inner.webp` | 330 × 592, RGBA | Upright cobalt inner pack. Same crimp and tear track. Keep the star and record visible in the top third. Reserve the lower panel around rows 425–500 for the slip. This single texture supplies the carton, the two packs in the sleeve, the extracted pack, the hand and the torn flap. |
| `bundle_sleeve.webp` | 640 × 567, RGBA | Registered cutout of the sleeve and its clip. The upper 124 rows are transparent. Packets lie behind the sleeve at (17,3) and (324,3), each in a 300 × 554 rectangle. Keep the two packets out of this texture. Leave room for the edition under the wordmark, at roughly x=118–352, y=393–450. |
| `lottery_mat.webp` | 1000 × 478, opaque | One uninterrupted linoleum surface. Keep the center low contrast and put any wear near the edges. |
| `foil_inside.svg` | 300 × 44, transparent outside the printed band | Full-width security band with outlined lettering. A guaranteed pack displays it between about rows 500 and 545. Moving gold light is applied at runtime. |

**Edition and series overlays.** The edition SVGs use transparent canvases. Keep their viewBoxes and italic slip alignment: `edition_blue.svg` 443 × 92, `edition_copper.svg` 522 × 92, `edition_ivory.svg` 475 × 92, and `edition_original.svg` 507 × 92. The three collection SVGs (`roadside_seal.svg`, `neon_seal.svg`, `sunday_seal.svg`) are 240 × 64. Packaging samples their left emblem at roughly x=7–55, y=5–58. Keep edition and collection names off the underlying package prints so each physical copy can receive its own marks.

## Check an edit in game

1. In a disposable checkout, save a copy of the plate being edited. One quick registration check is to substitute the 330 × 592 red single for the cobalt inner pack.
2. Inspect the closed sleeve, slide it partway, and lift a booster lid. The new pack print should appear in the sleeve and wells, then follow the same pack into the hand. A liner-only change should affect the raised lid while leaving the insert material intact.
3. Check the vendor thumbnail and the actual scratch menu before enlarging the art. Look for colored fringes around the clip, a second seal on the front wall, lettering under the clip, or a jump as a pack leaves its well.
4. Restore the original file and allow Godot to reimport before saving the final change. Use the [opening authoring guide](scratch_openings.md) for changes to the physical interaction.
