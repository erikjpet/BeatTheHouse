# Urban layered travel artwork

Updated 2026-11-12. Five main scene PNGs and five matching neighborhood backdrops were edited with the built-in image generation tool from the existing admired venue artwork. Final PNGs are exact returned bytes, with no raster cropping, resizing, alpha rewriting or recompression.

## Layer contract

Each main RGBA PNG contains the original destination facade and its own continuously painted extended ground. Sky and far-neighborhood areas have been removed. Gas retains concrete fuel apron and open transparency between canopy/pumps; other destinations retain their own urban asphalt. Clear travel lanes have no stairs, vegetation, planters, fountains or crossing sidewalks. Backdrops are opaque RGB continuations of the corresponding original neighborhood, with the main destination and foreground ground removed. The Punchline remains the public comedy club, not an invented underground casino facade.

All main images are 1774 × 887. Backdrops are 1774 × 887 except The Punchline at its native 1773 × 887. Use each backdrop texture's native size when fitting it. Both walking and vehicle modes should use the same main scene crop, without a separate ground plane or mode-specific zoom.

Generated matte values are not binary: sampled solid door/road interiors are alpha251–254, and removed sky/gas canopy gaps are alpha0–1. Most removed sky pixels are exactly zero. Preserve these source bytes. Runtime cutout compositing promotes main-scene alpha>=0.80 to1 and suppresses alpha<=2/255 while preserving intermediate silhouette coverage; vehicle alpha uses its separate0.95 threshold. No painted checkerboard or visible distant city remains in the main layer.

## Measured source geometry

Coordinates below refer to final source pixels, not requested prompt positions. Leaf rectangles exclude fixed surrounding jambs; all are left-hinged. Inside points are slightly above the sill within the closed leaf. Each JSON road baseline is y843 (0.9503957). Measurements are visual edge estimates with a few pixels of shadow/antialias ambiguity.

- bar: leaf [1279,360]..[1478,657]; threshold [1378.5,665]; inside [1378.5,649]; approximate roof y309; clear road starts y724; suggested source top 0.323.
- corner_store: leaf [1304,415]..[1455,612]; threshold [1379.5,620]; inside [1379.5,604]; approximate roof y286; clear road starts y694; suggested source top 0.29.
- gas_station_casino: leaf [1289,468]..[1457,702]; threshold [1373,710]; inside [1373,694]; approximate roof y366; clear road starts y733; suggested source top 0.323.
- small_underground_casino: leaf [1243,434]..[1438,672]; threshold [1340.5,680]; inside [1340.5,664]; approximate roof y383; clear road starts y733; suggested source top 0.323.
- pawn_shop: leaf [1275,448]..[1448,663]; threshold [1361.5,668]; inside [1361.5,655]; approximate roof y357; clear road starts y710; suggested source top 0.323.

The source-crop values above are art recommendations. The integrated runtime uses one shared close frame at source width0.80 and top approximately0.30556 for the2:1 main textures, identical in all modes. This retains complete entrance leaves and signs, with a deliberately close pan; Corner Store's higher roof has less visible backdrop at that framing. The final JSON stores actual reference sizes, door polygons, hinge sides, thresholds, inside points, road baseline, sign rectangles, backdrop paths and layered_scene=true. Punchline has explicit backdrop_reference_size=[1773,887]. The former gas ground_band override is removed.

## Current native files and SHA-256

- exteriors/bar.png: 1774 × 887, RGBA, 1,768,549 bytes; c585c3be27d68aee1c722e729c9c5ea1b33d2a681651e4e73498c5952435f701.
- backdrops/bar.png: 1774 × 887, RGB, 1,930,502 bytes; 5d985b115913d2cbe7eadec3e3f5808afd4bbc2fdf8bcf41822e3fddd90917e7.
- exteriors/corner_store.png: 1774 × 887, RGBA, 1,519,148 bytes; 66707ca8d4da8dc7977731c42c3ad8ac643cc878752c9b7c69dd691b143ebefa.
- backdrops/corner_store.png: 1774 × 887, RGB, 2,279,939 bytes; fe025b9ad9f6b88aa3d3cc0358aa2e805ad9ad0694f153d3e30edce6de960bc5.
- exteriors/gas_station_casino.png: 1774 × 887, RGBA, 1,249,735 bytes; fa013a104cbd1445cb418cf568d7f7131a0205a359f6b0cffc18704a40d2a837.
- backdrops/gas_station_casino.png: 1774 × 887, RGB, 1,763,000 bytes; 972de0f1f2b7cbb311987b9afa63fdc7b252740907311ead87a0fb3a5c0b3793.
- exteriors/small_underground_casino.png: 1774 × 887, RGBA, 1,604,996 bytes; 49bb1047afd6729579f563fc9eeaea30443646c5e0bf276f138e8231d4c53f69.
- backdrops/small_underground_casino.png: 1773 × 887, RGB, 2,111,023 bytes; d6a8149da1eae25f472b2379e3bedbad7a948981761e2d3f4094f753cae1eefa.
- exteriors/pawn_shop.png: 1774 × 887, RGBA, 1,577,114 bytes; 33a7870d7bddda7c4b68ed65b312aa99f4b868d9fa530bdec36191d7e393f272.
- backdrops/pawn_shop.png: 1774 × 887, RGB, 2,350,897 bytes; 9ca2332a0230399bf8b6545ca05dc594d8a8503cc3c0a124d7003a8f48ac4f3e.

## Validation

Read-only Pillow checks loaded every PNG successfully and verified dimensions/modes, alpha extrema, inset leaf/clear-road regions, transparent sky regions and gas canopy gaps. SHA-256 was computed from final exact bytes. No raster file was rewritten by validation. Source contract checks verify normalized bounds, texture existence, full leaves below selected crop, inside positions within leaves and road below thresholds. UI/runtime playback evidence is separate from this art record.

- bar: door alpha252–254; road alpha251–254; removed-sky alpha0–1; exactly-zero share of sampled sky 95.529%.
- corner_store: door alpha252–254; road alpha251–254; removed-sky alpha0–1; exactly-zero share of sampled sky 98.038%.
- gas_station_casino: door alpha251–254; road alpha252–254; removed-sky alpha0–1; exactly-zero share of sampled sky 99.856%. Gas open-gap alpha0–1.
- small_underground_casino: door alpha253–254; road alpha252–254; removed-sky alpha0–1; exactly-zero share of sampled sky 97.265%.
- pawn_shop: door alpha252–254; road alpha252–254; removed-sky alpha0–1; exactly-zero share of sampled sky 97.794%.

## Exact generation/edit prompts

Each sequence starts with the original venue PNG as the edit target. Backdrop edits also use the original venue PNG. Follow-up main-layer edits use the preceding generated main layer; final outputs are the last main prompt and the backdrop prompt for each destination.

### bar

**bar facade prompt**

Use case: background-extraction. Edit the exact supplied existing BAR game exterior, preserving its admired dark purple/teal neon pixel-art look, architectural facade detail, BAR letters, window bottles, amber rippled glass, burgundy closed door with left hinges and brass right handle. Produce ONE main foreground layer PNG at native 1774x887 (2:1). Remove ALL distant neighborhood architecture and sky from above/behind the low teal bar facade, leaving real alpha transparency; the buildings, trees, sky and far streetlamp must NOT be baked in this layer. Preserve only the primary low bar facade and its original left/right foreground wall edges. Recompose the complete low bar facade slightly upward, keeping its apparent scale and detail, so low roofline is around y=350 (40% height), full door leaf x=1278..1476 and y=390..660, doorstep at y=671. Ground and facade must be PAINTED TOGETHER as one coherent scene: extend the original pavement and atmospheric asphalt downward to the bottom edge, not a separate strip or flat color. Continuous sidewalk directly along the bar at y=670..705, curb near y=709, broad clear asphalt street across full width y=710..887 with subtle textured wet magenta/amber reflections continuing naturally from the original art. The full lower 20% must be opaque continuous driveable road, no stairs, plants, planters, flowers, fountains or crossing sidewalk in it. Road is uninterrupted at baseline y=843. Preserve original sign/window/facade relationships; only translate/recompose as needed for extended roadway. Real transparency in all sky/city regions above and behind the low facade, not black or painted checkerboard. Do not draw backdrop buildings, sky, people, vehicles, text beyond BAR, labels or UI. This is not a new design; preserve the original venue.

**bar facade edit prompt**

Edit only this foreground BAR layer. Preserve all facade design and detail, BAR neon, bottle windows and actual closed door. The top empty sky region MUST remain fully transparent alpha=0. All actual foreground materials (wall, door, windows, sidewalk and road) MUST be completely opaque alpha=255, with no broad translucency at all. Only a narrow silhouette antialias edge may have intermediate alpha. The previous file incorrectly made most road pixels alpha251..254; repair this to exact255 over the full solid lower ground and facade interiors. Also increase road height: move the whole facade plus doorstep and sidewalk UP by30 pixels while retaining their sizes, and extend the existing wet asphalt seamlessly to bottom. Main low roof then around y310; door leaf x1279..1478,y359..655, doorstep center around y662, sidewalk/curb ends near y718. Asphalt lane y719..887 is one continuous textured surface, no seam/strip, no extra ground plane. Full canvas remains1774x887. Do not add neighborhood, sky, buildings or backdrop in the transparent area. No people, cars or new text. Exact alpha0/255 foreground cutout with opaque integrated road.

**bar backdrop prompt**

Use case: precise-object-edit. Edit this existing BAR street illustration into its matching BACKDROP-ONLY layer. Preserve the admired existing distant apartment neighborhood, brick rooftops, fire escapes, water tank, warm/cyan windows, trees, distant streetlamp and purple clouded night sky in exactly the same style and approximately the same positions. REMOVE the complete foreground BAR facade, teal wall, BAR lettering, bottle window, bar door, sidewalk and asphalt road. Seamlessly fill all the formerly occluded lower region with the continuation of the mid-distance neighborhood: dark building walls, dim windows and subtle distant alleys, no new important detail. This is a secondary far layer behind a separate foreground facade, not a new foreground scene. Preserve original sky and roofline composition. Native 1774x887 (2:1), opaque full-bleed PNG with no transparency. No destination sign, main bar facade, foreground roadway, text, people, vehicles, UI or watermarks. Do not add a black strip at the bottom; paint the whole background coherently.

### corner_store

**corner store facade prompt**

Use case: background-extraction. Edit the supplied exact corner STORE exterior into a two-layer game scene's MAIN foreground PNG. Keep the original sharp chunky purple brick, exact cyan/magenta striped awning and STORE word, stocked display windows, LOTTO sign, silver-framed blue glass closed door, left hinges and right handle. Native1774x887, 2:1. Remove the entire distant city/sky and the high second-floor brick stories/windows, leaving REAL TRANSPARENT alpha above a low shop roofline around y=350 (40%). Do not retain a giant upper brick wall. Recompose the lower store front upward by about90 pixels: awning around y=380..454, full actual closed door leaf x1304..1455,y455..651, threshold center1379.5,657. Keep useful facade and left blank brick wall below low roofline. Integrate the main facade AND original street pavement as ONE coherent artwork: sidewalk y660..695, curb ends y711, then broad uninterrupted asphalt from y712 to bottom887 with original chunky magenta/cyan wet reflections naturally extended, no pasted separate ground strip. All opaque foreground wall, glass, door, pavement and road pixels must have alpha255, not translucent. Sky/city region alpha0; only narrow silhouette edge may antialias. Road baseline y843, clear of stairs, planters, flowers, fountains, people, vehicles or crossing sidewalk. Preserve venue design and details rather than redesign. No other text, UI, guide lines or checkerboard; no sky/city baked into alpha gaps.

**corner store facade edit prompt**

Edit this exact transparent STORE foreground. Keep the low roofline at y360 and keep all design/style. The storefront below the roof is too low. Move the striped awning, STORE sign, entire merchandise windows and exact door UP by50 pixels, preserving their sizes. Door leaf currently x1304..1455,y500..696 must become x1304..1455,y450..646. Doorstep becomes y652. Move sidewalk and curb UP by50pixels too; remove the bottom50pixels of blank facade base and reduce the blank purple brick gap above awning as needed. The road begins y718 and extends to887 with continuous chunky wet cyan/magenta reflections; paint more of the SAME asphalt, no pasted band. Keep transparent sky above the low roofline. Opaque255 foreground interiors, transparent0 sky, no backdrop city. No extra words, cars, people or objects. Preserve native1774x887 canvas and exact venue identity. Do not change the design or shrink the door.

**corner store facade final prompt**

Translate the ENTIRE existing STORE foreground including low roof, brick wall, awning, all windows, full door, doorstep, sidewalk and curb UP by exactly45pixels. Do not resize any element. Current roof at360 becomes315, current door leaf y480..678 becomes435..633, doorstep~685 becomes640, curb~757 becomes712. Then paint more of the SAME coherent wet asphalt street down to bottom887, preserving the magenta/cyan reflections and continuous texture, no visible new strip or seam. Keep native1774x887, same horizontal positions, exact design/lettering/materials, genuine transparent area above the raised roof and no city/sky baked there. No other changes. No people, vehicles, new text or UI.

**corner store backdrop prompt**

Use case: precise-object-edit. Extract and extend the BACKGROUND neighborhood from this exact corner-store illustration, keeping its admired crisp purple/blue night city style. Retain distant cyan/warm-lit towers, low roofs, water tanks, antennas, fire escapes, orange streetlamps and purple cloudy sky from the upper-left neighborhood, extending that same neighborhood coherently across the full width and downward behind the former destination. Remove ALL main foreground shop brick building including its huge upper wall/windows, its striped STORE awning, merchandise, LOTTO, shop door, foreground sidewalk and road. Replace those occlusions with continuous dimmer mid-distance residential/commercial architecture, rooftops and distant alley depth, no foreground destination. Native1774x887,2:1 opaque full-canvas RGB backdrop. No readable words or signs, people, vehicles, main shop, empty color bands or UI. Preserve existing illustrated look, no new palette or photorealism.

### gas_station_casino

**gas station casino facade prompt**

Use case: background-extraction. Edit the supplied GAS/CASINO illustration into its MAIN foreground layer. Preserve the exact original neon cyan/magenta station canopy, GAS word spelled G-A-S, CASINO spelled C-A-S-I-N-O, pump pair/nozzles, purple brick casino facade and its closed silver/blue glass door with left hinges and right handle, windows and lighting. Native1774x887,2:1. Remove all distant sky, hills, town, shrubbery and guardrail, leaving actual TRANSPARENT alpha sky/city regions, including the open gap BETWEEN canopy support columns and around pump silhouettes. Do not bake any dark hills or city into those open holes. Recompose the station upward and enlarge the door subtly: canopy top around y350..410, pumps bottom y655, casino building low roof at y415, complete closed entrance leaf x1297..1436,top y450, bottom y655, sill center1366.5,662. Primary architecture scale/detail and design should be retained as much as possible. Paint the station's own continuous poured-CONCRETE fuel apron together with facade and pump bases, extending from around y650 all the way to bottom887, with coherent gray-purple slab joints, subdued wear and existing magenta/cyan reflections. This is a fuel forecourt, NOT an asphalt street. Lower y700..887 is clear open concrete for vehicles, baseline843, no curb/sidewalk crossing it, no steps, shrubs, planters or props in lane. Only small door sill local to entrance and short pump-island yellow safety outlines above y690. All foreground material opaque alpha255, transparent areas alpha0. No people, vehicles, new text, extra signs, UI, guides, checkerboard or separate ground-strip seam.

**gas station casino backdrop prompt**

Use case: precise-object-edit. Turn this exact GAS/CASINO illustration into its BACKDROP-ONLY image. Preserve the original purple clouded sky, layered low hills, scattered hillside homes, warm-lit small town, modest towers and distant orange streetlamps at their present scale and general placement. Remove every foreground fuel-station element: GAS canopy, both pumps and supports, CASINO building, signage, door, windows, concrete apron and guardrail. Seamlessly fill their entire occluded region with dim open violet roadside terrain and subdued shrubs leading toward the same distant town, continuous to bottom edge. Preserve outdoor highway-edge town identity, not a dense urban canyon. Native1774x887,2:1 opaque full-bleed backdrop; no transparency. No readable text, destination station, foreground service ground, people, vehicles, UI or watermarks. Match the source's crisp neon illustrated style and palette.

### small_underground_casino

**small underground casino facade prompt**

Use case: background-extraction. Edit this exact THE PUNCHLINE public comedy club image into a main foreground cutout PNG. Preserve the admired purple brick facade, exact THE PUNCHLINE marquee and warm bulbs, OPEN MIC microphone poster, comedy masks, cyan/magenta wall tubing, lamps, windows and burgundy closed paneled door with left hinges, brass right handle and textured glass. It remains a public comedy club, NOT a visible casino, no gambling additions. Native1774x887,2:1. Remove all distant rooftops, neighboring upper buildings, skyline and purple sky: real alpha transparency behind and above the main low club roof. Recompose the complete club front into band y350..665: low roof at y350, full actual door leaf on RIGHT x1243..1438,y390..658, threshold x1340.5,y665. Main facade may become slightly less tall to accommodate this but preserve horizontal positions, architectural identity, signage and all details. Marquee around y380..485, posters underneath to y640. Extend its own original continuous sidewalk and wet asphalt as ONE scene: shallow sidewalk y667..702, curb ends y713, unobstructed horizontal road y714..887 across entire width with original warm/magenta/cyan light reflections naturally extended. No separate ground strip or texture seam. Clear lower vehicle ground at baseline843, no stairs, objects, plants or sidewalk crossing the road. All actual foreground pixels opaque alpha255, removed skyline alpha0. No city in transparent gaps, no people/vehicles, no added text, UI, coordinate guides or checkerboard.

**small underground casino facade edit prompt**

Keep this exact transparent PNG and make one obvious composition correction: the thin asphalt strip at the bottom must become a BROAD STREET covering the entire BOTTOM QUARTER of the image. Raise the entire illustrated club facade, complete door, doorstep and sidewalk upwards by140 pixels without changing their scale or design. Thus the curb must be around y680 instead of y820, and asphalt fills y680..887. The new empty lower area must be painted as a seamless continuation of the existing wet asphalt, with natural pink/cyan/gold reflections, not a separate strip. Keep all building and sign detail, THE PUNCHLINE, OPEN MIC, comedy masks and closed door. Keep canvas1774x887 and real alpha transparency above the newly raised facade. Do not add buildings or sky behind it. Prioritize the substantially enlarged foreground road and raised whole facade, not the old vertical placement. Opaque main surfaces, no people/vehicles/UI.

**small underground casino facade final prompt**

The composition is too high. Edit this transparent THE PUNCHLINE foreground by moving the ENTIRE club facade, door, signage and sidewalk DOWN by exactly120 pixels, without changing width, size, designs or style. Current roof begins y167 and should begin y287. Current door leaf y220..558 should become y340..678. Current threshold near y566 should become y686. Current curb y620 should become y740. Preserve the continuous wet street below the new curb, still filling bottom887 without a seam. Keep native1774x887, true transparent upper region, no added background city/sky, no people/vehicles. Do not move farther than120pixels, do not redesign anything. Main facade and ground remain one integrated painted image.

**small underground casino facade height prompt**

Make one precise proportion correction to this exact transparent THE PUNCHLINE foreground. Keep the building floor/threshold and sidewalk fixed at their current y~690 and curb y~732. SHORTEN THE ENTIRE FACADE VERTICALLY by about20percent, compressing it downward toward its fixed floor: its top roofline currently y280 must now be y350. All facade components including doorway, marquee, posters and windows should become proportionately shorter in height within y350..690, while their widths, horizontal positions, colors and designs stay the same. Door leaf should therefore be x1243..1438,y400..674. The top formerly occupied y280..350 must become real alpha transparency so more separate neighborhood is visible. Do NOT move the ground or change the broad wet asphalt below curb. Canvas1774x887 unchanged. Preserve exact THE PUNCHLINE and OPEN MIC lettering, all style, brass handle and shut door. No new background, no people/vehicles or UI. This shorter vertical facade is deliberate game framing, not a different building.

**small underground casino backdrop prompt**

Use case: precise-object-edit. Convert this exact THE PUNCHLINE scene into its separate BACKDROP ONLY. Preserve the current purple clouded sky, office skyline including warm lit tall central tower, commercial brick roofs, water tank, rooftop equipment, dim cyan/warm windows and distant streetlamp. Remove the complete foreground comedy club facade, THE PUNCHLINE marquee, door, posters, neon tubing, sidewalk and road. Fill behind that removed occlusion with a coherent continuation of the same mid-distance commercial neighborhood: building walls and roofs, dim windows and distant alley depth, slightly subdued because a separate foreground facade will be drawn in front. Native1774x887,2:1 opaque full-bleed image. No destination entrance, foreground road, legible signage/text, comedy posters, people, vehicles, UI, blank bands or watermark. Retain the original admired art style and palette.

### pawn_shop

**pawn shop facade prompt**

Use case: background-extraction. Edit this exact SAL'S PAWN SHOP scene to separate MAIN foreground from neighborhood. Keep the admired purple-brick shop facade, exact SAL'S PAWN SHOP sign, yellow three-ball emblem, cyan/yellow neon border, barred guitar/radio/camera/jewelry display and reinforced closed metal/wire-glass door with left hinges/right brass handle. Remove ALL background roofs, warehouse buildings, power lines, skyline and sky from above/behind main shop, leaving actual alpha transparency. Native1774x887,2:1. To add a substantial road, recompose the complete primary shop facade into y350..670, low roofline y350, display and sign retaining their proportions, full door leaf around x1274..1448,y420..665 with actual sill center1361,671. Keep horizontal scale, modestly shorten vertical facade if needed; do not simply leave original low entrance at y770. Integrate original purple sidewalk and dark asphalt as ONE painted continuous scene: sidewalk directly under facade y672..707, curb ends y716, broad clear asphalt road y717..887 with yellow/cyan/magenta wet reflections naturally extending from the original. No separate flat strip or pasted road band. Clear vehicle lane baseline y843 with no stairs, plants, planters, fountain or sidewalk crossing. All main surfaces fully opaque alpha255, sky fully transparent alpha0. No city baked into holes, no people/vehicles/UI, no added words, no checkerboard or guide marks.

**pawn shop facade edit prompt**

Make only a vertical layout change to this exact transparent SAL'S PAWN SHOP foreground. Keep the roofline fixed at y365. Shorten the primary building vertically by60pixels, anchored at its fixed roof: its floor and doorway threshold currently y733 should rise to y673. Door top should stay around y435, door bottom around y667. Shorten the door and display region moderately, preserving their exact widths, materials, sign, barred merchandise, hinges, handle, closed state and designs. Raise the entire sidewalk/curb by60pixels so curb ends near y713 rather than773. Seamlessly extend the existing textured wet asphalt to fill y714..887 as a broad coherent road with the same cyan/yellow/magenta reflections. Keep all horizontal positions,1774x887 canvas and transparent sky. No extra ground plane/band, no city, no people or vehicles.

**pawn shop backdrop prompt**

Use case: precise-object-edit. Extract this exact scene's distant neighborhood as a BACKDROP ONLY, keeping the existing purple cloudy night sky, modest mid-rise blocks, weathered commercial brick roofs, warehouse siding, vent equipment, power lines and warm/cyan windows. Remove the complete foreground SAL'S PAWN SHOP building including its roof/parapet, sign, display, door, foreground sidewalk and road. Seamlessly fill their former occlusion with the same dimmer commercial/warehouse neighborhood continuing downward, rooftops, walls and distant alley depth, no new foreground destination. Native1774x887,2:1, opaque full-bleed PNG. No readable signage/text, pawn shop facade, jewelry/guitar display, people, vehicles, UI, blank bands or watermark. Preserve admired original illustration style and colors.

## Retired travel ground atlas

The original asphalt, concrete and gravel strips predate the integrated ground in each exterior. The built-in `image_gen` tool generated the atlas on 2026-11-11 without reference images. Commit `f35ba137b` preserves the exact 1774 × 887 RGB PNG (1,462,221 bytes, SHA-256 `952f8f3bcbd95d48ef27edebda5f56dbcac4309ad6d21ddab3eb6b3993c78df7`) and the sampling notes.

### Original generation prompt

```text
Use case: stylized-concept.
Asset type: a clean replaceable ground-material atlas for a low-resolution pixel-art nighttime game cutscene.

Generate exactly one opaque PNG image with native 2:1 width-to-height aspect ratio, ideally 2048 by 1024 pixels. Fill the canvas edge to edge with THREE separate horizontal material strips of EXACTLY EQUAL HEIGHT, stacked directly on each other. Every strip spans the entire image width. Sharp material change at one-third and two-thirds height, with NO borders, padding, labels or separator graphics.

TOP THIRD: dark urban asphalt. Black-purple base with sparse coarse low-contrast pixel grain, a few restrained desaturated cyan and warm-brown microflecks. No road paint or other markings.
MIDDLE THIRD: muted dusty purple-gray concrete slabs. Even flat concrete, only a FEW broad slab seams in very low contrast. Huge simple rectangular slabs, far larger than paving bricks. No stripes, kerbs or added details.
BOTTOM THIRD: dark crushed gravel and packed earth. Low-contrast naturally clustered small pebble pixel texture, muted deep violet-black and warm charcoal-brown. No plants or objects.

View is a completely flat straight-on orthographic material swatch, not a landscape or scene. No vanishing point, no perspective convergence, no directional depth, no horizon. Each material stays even in scale, color, texture density and brightness throughout its whole strip. Prefer horizontally seamless left and right edges. Restrained nighttime black-purple, dusty lavender-gray, muted cyan and warm-neon reflected microtones matching a moody pixel-art street game. Crisp deliberate square pixels and small pixel clusters, no smooth photorealistic noise, no blur.

Critical functional requirement: this texture will be sampled across almost its full horizontal width using internal vertical bands y=0.08 to 0.23 for asphalt, y=0.41 to 0.56 for concrete, and y=0.75 to 0.90 for gravel. All those bands MUST contain only the flat ground material, absolutely no drawn objects or markings. Ground is the only subject.

Do NOT draw any objects, people, vehicles, buildings, windows, signs, neon signs, grass, flowers, trees, bushes, stairs, steps, fountains, drains, manholes, railings, lane lines, lane paint, road markings, curbs, cables, litter, silhouettes, footprints, cast shadows of props, text, letters, labels, watermark, frame, panel border or separators. No vertical walls, no 3D raised edges, no scenery. Three plain empty material swatches only.
```
