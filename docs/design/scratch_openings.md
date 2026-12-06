# Authoring a scratch opening

The same Godot presenter opens a wrapper bought during a run or taken from the home Bag Shelf. Completing the foil tear, sleeve pull or lid lift grants and saves the contents. The reveal receives that result and uses its ticket copies, sealed child packs and collectible in their granted order. A sealed child stays sealed until the player opens that copy. Ticket payouts stay under the scratch coating.

## Add a presentation

1. For a new collection, register the set in `ScratchPackSeries.SETS`. Its existing wrapper art and collection tint work for all three formats. To change one format, add an `opening_styles` entry such as `{"pack":"neon_pack"}`. Neon Nights is a working example.
2. For a new look, duplicate a resource in `data/scratch_openings/`. Set its wrapper texture, seam, pull entrance, timings, accent and sound cues. Foil packs open along the top crimp in either direction. Bundle sleeves and carton lids follow the seams in their artwork. Each entrance can be combined with any seam. Set `wrapper_finish` to choose matte, violet, pearl, gold or prism ink. Neon Nights uses violet and Sunday Edition uses pearl. A pack’s public `guaranteed_foil` flag adds a gold security band. Foil tickets have a separate prismatic print finish. Reduce Motion keeps a fixed reflection.
3. A product defaults to the profile with its catalog ID. To share another profile, set `opening_style` on the product definition. A collection override takes precedence. A missing profile uses the standard foil pack. New merchandise still needs its normal catalog, collation and inventory definitions.
4. For a new physical mechanism, add its option in `scratch_opening_profile.gd` and its UV cut in `scratch_wrapper_animation.gd`. Extend the pull entrance in `scratch_opening_stage.gd` when a new movement is needed. The presenter handles timing, input, nested items, compact layouts and completion.

The reveal reads the actual finish, misprint, guaranteed-foil flag and collectible tier. **Next pull** advances one item, **Reveal all** lays out the full contents, and **Reduce Motion** shows that sheet after the player opens the seal. On a pack, grip either top corner and tear to the opposite edge. The slit and loose foil follow small curves within the top crimp. Release to pause and regrip the tip. Left or Right starts at the corresponding opposite corner, and Enter continues. A pearl-blue glow indicates standard prints, gold indicates one foil, and violet with teal indicates two foils. The light reads the same deterministic finish rolls as the granted tickets. Ticket identities and prizes stay hidden until their respective reveals. On a bundle or box, pull the marked tab or press its direction in steps. Leaving before the seal breaks keeps the item unopened. Holding a revealed pull keeps it on the mat for inspection.

## Presentation references

| Source | Design decision |
| --- | --- |
| [TCG Companion](https://tcgcompanion.app/packs/) | Its seal drag also has a button. On this mat each wrapper has a physical gesture and a keyboard equivalent. |
| [Pokémon TCG Pocket design interview](https://corporate.pokemon.co.jp/en/topics/detail/t-28/) and [Godpack simulator](https://godpack.gg/pack-simulator/) | Sound accompanies newly torn foil. The narrow seam gives a finish hint before the first ticket is dealt. |
| [PackDraw](https://intercom.help/packdraw/en/articles/11081826-normal-mode) | Its pack-by-pack sequence gives each result a distinct turn. Numbered pockets here show where each revealed item went. |
| [HypeDrop](https://www.hypedrop.com/blog/what-are-the-different-pvp-modes-on-hypedrop/) and [Skin.Club](https://skin.club/en/battles/new) | Their special reveals distinguish exceptional drops. Here a foil guarantee, double strike or collectible earns a physical inspection stamp. |
| [Card Pack Sim](https://cardpacksim.com/how-to-play) and [Hearthstone](https://news.blizzard.com/en-us/article/23999067/introducing-mass-pack-opening-the-new-way-to-open-your-pre-purchase-bundles) | Individual reveals and a full summary suit different viewing speeds. The player can advance, hold or go straight to the selectable contents sheet. |
| [Fanatics Live](https://support.fanatics.live/en_us/instant-rips-r1eGexUDzg) | Recording the pull before the reveal protects interrupted openings. Both game entry points pass the already-granted result to the animation. |
