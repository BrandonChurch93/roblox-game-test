# Phase 8 findings (G8.3)

Critics on Opus, given only the captures, the UI checklist and the scale.

## Welcome Back, round 1 (captures `g8/step7/welcome_hd`, `phone_welcome`, `tablet_welcome`)

Mine 8, critic 6 (desktop 7, tablet 7, phone 6). Final 6.

Failures:
1. Vertical spacing off the scale: about 55 px above the footer divider on every size; empty bands above and below the content on the phone sheet; the panel about 20 px from the phone's top and bottom edges.
2. The title is centered on the phone and left aligned on desktop and tablet.
3. Claim is underweighted: a small label right aligned in an empty footer.
4. Two lines in the past tense: "Your pets kept earning while you were away.", "Your home's limit was reached."
5. The reward card is flat: no shine or pattern, nothing marks the moment.

Three changes: (1) the panel hugs its content, spacing on the scale, the note's space closes when hidden, one title alignment, a safe margin on the phone; (2) Claim the clear action (wide or centered under the hero, label at stat value size, the amount on it); (3) character on the reward card (pattern or shine, coin rim) and present tense copy.

## Egg Lab, round 1 (captures `g8/step4/desktop_upgrades`, `desktop_sell`, `phone_upgrades`, `phone_sell_empty`, `tablet_upgrades`, `tablet_sell`)

Mine 8, critic 6 (desktop 6, phone 7, tablet 7). Final 6.

Failures:
1. Cannot afford: the Buy button stays bright green beside the red "Need $X more".
2. The Meteor Egg shows the fallback glyph in Sell while the other eggs have art.
3. The Sell tab has no total for Sell all and no strong number; a large empty area under few rows.
4. "Need $X more" breaks the price column; price pill widths vary.
5. The "Top level" badge is undersized beside the buttons.
6. The title is centered on the phone and left aligned on the other sizes.
7. The coin glyph has a "$" and the amount repeats it.

## Index, round 1 (captures `g8/step6/index_hd`, `phone_index_scrolled`, `tablet_index`)

Mine 8, critic 7 (desktop 7, phone 7, tablet 7). Final 7: passes.

Failures noted: green means claimed, the selected tab, Uncommon and progress, so the claimable milestone is not the loudest thing; finished districts have no done state on their chips; filled and outline glyphs mixed in the milestone row; milestone subtext at the floor; twelve "Not found yet" titles and flat silhouettes; tab row 4 px short of the grid edge, three gutters; phone panel close to the edges and its title centered; ghost text under the tablet fade. Three changes: the claimable milestone loudest (claimed quieter, selected tab not green); a collection book feel (silhouette rim, a quieter not found line, a done mark on finished districts); type and glyphs (subtext one step up, a bold count, one glyph style, one gutter, one title alignment).

Shared by all three: the sheet title is centered on the phone and left aligned on desktop and tablet, and the phone sheet sits about 20 px from the screen's top and bottom.

## Welcome Back, round 2 (captures `g8/r2/welcome_desktop`, `welcome_phone`, `welcome_tablet`)

Mine 7, critic 5 (desktop 7, tablet 7, phone 5). Final 5.

Failures: (1) the phone card keeps the screen's height, about 75 px empty above the hero and 85 px below Claim; (2) the phone title starts about 100 px in while the content starts at 33, and the card top sits in the engine button band; (3) the capped Home limit tile only gets a thicker border, which reads as selected; (4) the note carrying the news is the smallest, most muted line; (5) "Your home's limit is full." is odd, and nothing says only the limit was paid; (6) the Claim button's gloss strip reads as a progress bar; (7) the coral close competes on a reward card; (8) tiles flat while hero and button have shadows; (9) "50% of income" close to its tile edge; (10) the hero subtitle is generic.

Three changes: (1) size the phone card to its content, below the engine band, title on the content edge; (2) make the cap clear (warning tint on the tile and the note's glyph, note at body size, copy with the away time and the limit from data); (3) soften the Claim gloss and make the close neutral.

## Egg Lab, round 2 (captures `g8/r2/lab_*`)

Mine 7, critic 6 (desktop 6, tablet 6, phone 6). Final 6.

Failures: (1) red "Need X more" pill beside a grey Buy: two controls for one state, red the loudest thing; (2) Nest Radar description clipped with an ellipsis; (3) "+5% luck" against "16% faster" against "10 s"; (4) green tiles for part levels and for the top level; (5) "Level N of M" very small; (6) scroll edge reads hard, desktop scroll bar near the border; (7) the Sell total pill looks like a button; (8) coin glyph totals against "$30 each"; (9) every green egg sells for the same price; (10) "Sell all" text contrast; (11) an empty band under few Sell rows; (12) the Pond Egg pale on its well; (13) phone title out of line with the content; (14) phone shows three rows, the footer hint takes room; (15) the close button about 12 px past the content's right edge.

Three changes: (1) one control for the short state, red kept for errors; (2) a plain total with a label, one currency style, a valid Sell all pair; (3) layout: no empty band, a soft scroll edge, a fourth row on the phone, the title and close on the content edges, descriptions that wrap.

## Egg Lab three changes

Three changes: (1) mute Buy when short and give price pills a fixed minimum width; (2) a stronger Sell tab (each row's total, a bolder value, a total line or a panel that shrinks to content, real art for every egg); (3) details: Top level badge at button height, one title alignment, one "$", the desktop scroll bar off the border, top margin on the phone.

## Welcome Back, round 3 (captures `g8/r3/welcome_*`)

Mine 7, critic 6 (desktop 6, tablet 6, phone 6). Final 6.

Failures: the hero's coin and total sat off center against the stat row; five accents at once (green hero, yellow coin, orange tile, orange note fill, teal button); the limit said twice (tile and note); "Your home's limit is full." does not say what was lost; the phone card sat low.

Three changes made: (1) hero group centered on both axes; (2) stat tiles all neutral, the capped tile keeps only a Warn outline, the note loses its fill and leads with a Warn clock badge; (3) the note names the unpaid time from data ("{over} is past your limit. A bigger home pays for longer."); the phone card is centered in the room below the engine band.

## Egg Lab, round 3 (captures `g8/r3/lab_*`)

Mine 7, critic 6 (desktop 6, tablet 6, phone 6). Final 6.

Failures: short price tags outlined like controls; no balance shown to read "Need ... more" against; unlabeled totals; "$" totals beside a coin glyph; Sell one and Sell all both offered for a single egg; an empty band under few Sell rows.

Three changes made: (1) a short price is plain red text with a muted coin, no pill, and the Top level chip is quiet Sand; (2) the player's cash sits beside the tabs; (3) each Sell button carries its total ("Sell all for $120"), and one egg gets one "Sell for $30" button.

## Welcome Back, round 4 (captures `g8/r4/welcome_*`)

Mine 8, critic 7 (desktop 7, tablet 7, phone 7). Final 7. Passes.

Critic notes carried to the quality loop: the hero reads as a tidy card, not a moment (no handmade detail); green hero beside a teal Claim, five accents; "50% of income" tight in its tile; tile glyphs small and lighter than the header glyph; the total shown twice (hero and button); the warning shown twice (tile outline and note). Applied after scoring, copy only: "Your pets earned this while you were away." and the tile reads "Away limit", the same words as the Home screen.

## Egg Lab, round 4 (captures `g8/r4/lab_*`)

Mine 7, critic 6 (desktop 7, tablet 7, phone 6). Final 6.

Failures: the last visible row cut through its letters at the list edge; a phone row showing only a border arc; desktop shows four and a half rows with room to spare; "$" in sentences against the coin glyph on tags; pale egg thumbnails on Sand; Sell one buttons out of line because the Sell all widths differ; four equal green buttons; "10 s warning"; "Each level does more." says nothing.

Three changes made: (1) the list fade keeps its edge band solid (`PanelFadeSolid`) and a down arrow sits in it while more rows are below (every panel); (2) egg wells take the kind's color wash, shared with the Eggs screen through `Preview.eggStage`; sell rows match upgrade rows at 96; (3) every cash Sell button is one width (`LabSellAllWidth`), so Sell one lines up; the hint now says what the green value means.

## Egg Lab, round 5 (captures `g8/r5/lab_*`)

Mine 7, critic 6 (desktop 7, tablet 7, phone 6). Final 6. Round 5 of 5: carried to the quality loop.

Carried, in the critic's order: (1) size the list so the next row peeks by about a third on every device and never ends on a card border (phone ends exactly on the third card's bottom); (2) upgrade row hierarchy: the price as the main element, the shortfall a smaller line with only the number red, and capture an affordable row with its pressed state; (3) use the room on desktop and tablet (five full rows, no dead band above the hint); one coin glyph style (muted outline in short rows, gold in the balance); "10 s warning" unit spacing.

Checked and kept: every egg of a district sells for the same price because `Formulas.eggSellPrice` depends on the district and the session multiplier only. Logged for Brandon as a balance question, not a UI defect.

## Gym, round 1 (captures `g8/r5/gym_*`)

Mine 6, critic 6. Final 6. Changes made: the price rides on the cash Buy button (coin glyph and amount) with the PriceTag shown only when short (`ShortOnly`); the status ring was replaced by a Mint badge with a shoe; the first district not yet ready is outlined and reads "Sprint 17 · 4 to go" (`Gym.NeedToGo`); the grid header reads "Districts"; the phone sheet drops the footer hint so the list keeps its height; the list fade carries the down arrow.

## Home, round 1 (captures `g8/r5/home_*`)

Mine 6, critic 6. Final 6. Changes made: prices on the buy buttons (Upgrade and decor Buy), the PriceTag shown only when short; the wallet of the tab's currency at the right of the tab bar (Cash on Home and Gate Lock, Gems on Decor, none on Paint); stat rows at Body size; "Away limit" for the offline stat; the phone sheet sizes (`HomeSheet`) so both cards and Upgrade fit without scrolling; paint swatches sized so both palettes fit a phone without the fade over a swatch; the Next card badge in Mint.

## Gym, round 2 (captures `g8/r6/gym_*`)

Mine 7, critic 7.5. Final 7. Passes.

Carried to the quality loop, in the critic's order: (1) the fade still lets the clipped card's border through at its edge, the arrow sits close to the divider, and the top edge after a scroll shows a ghost card; (2) the next district's Ink outline reads as focus, not a goal (an accent outline or a small progress bar); (3) on desktop and tablet the districts are a full scroll away while the panel uses half the width; (4) the scrollbar sits on the panel border with no inset; (5) the XP bar is Mint where the board draws Teal; check the green rate and "Ready" text against `Theme.TextPairs`.

## Home, round 2 (captures `g8/r6/home_*`)

Mine 7, critic 7.5. Final 7. Passes. Fixed before the critic saw it: the chosen swatch name "Driftwood" was cut short on the phone; swatch names may now run `Space.XL` past the swatch.

Carried to the quality loop, in the critic's order: (1) Home tab focus: a progress bar toward the next home's price in the Next card, a distinct glyph or silhouette for the next tier, and the Your home card's empty band under its stats; (2) the Gate Lock tab leaves about 40% of the panel empty (fit the panel to content or show the current lock and recharge); (3) desktop and tablet stat rows about 48 apart, sparse next to the phone; (4) Decor: the clipped fifth row shows ghost text in the fade, and five color dots do not say what furniture the theme brings; (5) the Need glyph is grey where the board draws it red; "Terracotta" on the phone runs past the content column; the panel title and the first tab both say "Home".

## Home tiers, round 1 (captures `g8/tiers/tNN_{day,night,inside}`)

Mine 7, critic 6 (tiers 1 to 8: 6; 9 and 10: 5). Final 6.

Failures: (1) no steady step up: 3 to 4 and 6 to 7 read the same size, 9 is a plain office tower on a small podium, 10 is less grand than 8 and 9; (2) the tier sign stands in front of a stand on tiers 3, 4, 5, 7, 9 and 10; (3) the mailbox sits in the fountain on tiers 8 and 10; (4) tier 2's sign blank by day; (5) two front palms cross the stand row and the porch incubators from the street; (6) one interior for all ten tiers, a bare ceiling, tier 10's pads spill past the rug; (7) every stand empty, so showcase lighting cannot be judged. Night: one tier 8 upper window unlit, tier 6 porch windows dim.

Three changes: (1) the size ladder (tier 10 tallest and widest with a roof terrace and wings, tier 9 a wider podium and a stepped tower with a lit crown, tier 7 lighter glass and one storey over 6, tier 4 wider than 3); (2) the yard (sign out of the stand row, mailbox off the fountain, palms out of the sight line, recapture with pets on the stands); (3) interiors (rug sized to the pads, one centerpiece per tier, ceiling detail).

## Home tiers, round 2 (captures `g8/tiers_r2/tNN_{day,night,inside}`)

Changes since round 1: sign and mailbox moved to the lawn left of the gate; verge palms only on the seams between plots; fountains moved to {-11, 14}; tier 4 widened, tier 7 one storey over 6, tier 9 a garage terrace and a stepped tower with a crown, tier 10 a stepped stack with a lantern; a sky band on tall panes; every window of the home always lit; pets rebase onto their points when the home rises.

Mine 7, critic 6 (day 6, night 7, inside 5). Final 6.

Failures: (1) one interior for all ten tiers, only wider; (2) tier 5 lower than tier 4 from the street; (3) inside, pets face away from the camera (the camera stood at the back of the room; pets face the street and the door); (4) long pets cross a neighbor pad; (5) interiors near white, bloom on the pendants; (6) the camera pulled back each tier, so the home stays the same size on screen, and the lot never changes; (7) no one design language, tier 9 reads commercial; (8) the right gate post covers the first stand; (9) yard pets are dark at night; (10) the lawn strip is empty; (11) tier 7 glass goes white at night; (12) bottom edge crops; (13) the car never changes.

Three changes: (1) the interior grows by tier band (materials, accent, furniture, one hero feature) with lower exposure; (2) showcase staging (pets face the viewer, stands clear of the gate, a key light per stand at night); (3) one fixed street camera for every tier, tier 5 over tier 4, lot upgrades by tier.

## Home tiers, round 3 (captures `g8/tiers_r3/tNN_{day,night,inside}`)

Changes since round 2: one fixed street camera for every tier; the inside camera stands at the front door, so pets face it; interiors by tier band (dining set from tier 3, chandelier, marble and a reading corner from tier 7); stands with a plinth, cushion, coral band and a spot light; larger aqua incubator domes; tier 5 over tier 4.

Mine day 7, night 7, inside 7. Critic day 7, night 7, inside 6. Final 6.

Failures: (1) the big wall shelf is empty in all ten rooms, a dark slab on 5, 9 and 10; (2) inside, only scale and floor change between tiers, no signature piece per tier; (3) tiers 8 to 10 inside: a uniform pad grid, the front row cut by the frame; (4) the yard stops growing at 8 to 10 (tier 9 has no fountain); (5) tier 9 reads as an office block by day and night; (6) tier 10 reads as a hotel, not the top home; (7) tier 7 reads as a taller tier 5; (8) stands and incubators dim at night; (9) showcase pets about 15 to 20 pixels tall from the street; (10) tier 3 plainer than tier 2. Also: pendant lights blown out to white blobs; the lounge rug cut off at the bottom left reads as a stray part.

Round 4 takes the cheap, high-value items first: (1) the shelf becomes a trophy wall that shows Index progress; (2) the room light hangs below the fixture; (3) stand pets draw larger; (4) tier 9 keeps the fountain; (5) the 8 to 10 inside frame tilts down.

## Home tiers, round 4 (captures `g8/tiers_r4/tNN_{day,night,inside}`)

Mine day 7, night 7, inside 7. Critic day 7, night 6, inside 6. Final 6.

Failures: (1) the trophy cups read as eggs on stems; gold and silver hard to tell apart; glass cups vanish on the dark boards of 5, 9 and 10; (2) stand pets still about 25 to 30 pixels from the street, the street lamp crosses the fourth stand, that pet muddy at night; (3) the yard is lopsided (every stand right of the path) and the lot never grows; (4) night windows are flat cream panels, glass tiers read as one lit slab; (5) the tilted 8 to 10 inside frame cuts the ceiling and the right column; (6) the fixtures and chandelier bulbs blow out, sun glare blobs on the glass; (7) interiors are a pad grid and barely step up from 1 to 6; (8) tier 9 has no front palms and reads as an office; (9) the trophy board and dark marble read near black; (10) tiers 5 to 7 blur together.

Round 5, the last round, takes the items that cost least for the most: (1) a cup shape and a light trophy board; (2) stand pets larger again and the stand light warmer; (3) softer window glow at night; (4) the inside frame between the two tried; (5) fixtures in a warm tint and no Neon; (6) palms on tier 9; (7) the dark marble and board lifted.

## Home tiers, round 5 (captures `g8/tiers_r5/{d,n,i}NN`)

Changes: cups as a bowl on a stem with a handle bar, one mid blue board, the emblem gone; stand pets at 1.8; room windows lit as storefront panes; warm fixture tint (still Neon); tier 9 palms and a lighter tier 9 and 10 marble; the street camera 6 studs left; the 8 to 10 inside frame between the two tried; tier 2 awning bulbs every 4 studs to stay at 449 of 450.

Mine day 7, night 6, inside 7. Critic day 7, night 6, inside 5. Final 5 (the lower inside score). The last round: carried to the quality loop.

What improved, by both reads: stand pets read from the street, the lamp clears the stands, tier 9 has a yard, the lit rooms show through the ground floor windows.

Failures left, most important first: (1) inside, pets read as sitting off their pads: swimmers and fliers drift beside their ring (i01 fish, i03 flame, i06 bee, i08 to i10 dolphin, shark, fairy); check first whether it is the idle drift or a pad offset; (2) the high tier rooms are a grid of identical pads, with no new decor past the tier 7 chandelier and marble; i03 and i04 are the same room; (3) the cups still read as crystal balls with small wings, and frosted and silver are close; the wall does not grow with the tier; (4) the white rug, pale pads and pendants bloom at 7 to 10; the pink lounge rug slab cuts the lower left corner; the sofa clips the dining set at 7 and 8; (5) night: the gate and name signs are blank at tiers 1 and 2; upper floor panes are flat lightboxes (7, 9, 10); the gold stand pet is a brown silhouette; low tier roofs go near black; (6) day: the tiers share no design family and richness is not monotonic (6 reads below 5, 7 is 5 enlarged); the lot (garage, car, gate, hedge, incubator row) never changes; tier 9 blends into downtown; back row stands hide behind the front row and the gate pillar.
