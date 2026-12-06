# 08 · UI and UX

The interface is half of what makes a Roblox game feel premium. Build it as a small design system first, then build every screen from that system.

`reference/ui/` holds six reference boards drawn from these tokens by `kit/tools/ui_boards.py`. Read them with the Read tool before you build the components, the HUD and each screen. They are the floor: match their weight, spacing, color use and calm, then do better.

| Board | Shows |
|---|---|
| `01-tokens-components.jpg` | Color roles, rarity colors, the type scale, buttons in every variant and state, a panel with tabs and cards, price tags, bars, rings, a toast, a banner, glyphs |
| `02-hud-phone-on-foot.jpg` | The whole HUD at 844 by 390 with the engine's own touch controls drawn as ghosts |
| `03-hud-desktop-driving.jpg` | The HUD at 1920 by 1080 while driving during a job |
| `04-screen-pets.jpg` | The Pets screen, Home tab |
| `05-screen-shop-details.jpg` | The Shop on the Eggs tab with the Details overlay |
| `06-hatch-reveal.jpg` | The hatch reveal for a Legendary |

What the boards are not: the font is a stand in, the backdrop is a flat sketch of the 3D view, glyphs are simplified, and every name and number is sample data. Real text comes from Config and state.

## 1. Principles

1. **Calm by default, loud on purpose.** The HUD is quiet. Color and motion are saved for rewards, rare things and alerts.
2. **One style everywhere.** "Sticker" UI: warm paper panels, a dark ink outline, a soft drop, rounded corners, bold type, one accent color per action.
3. **Thumb first.** Every screen works one handed on a phone in landscape. The tappable area of every control is at least `Theme.Layout.TouchTargetMin` on each side, even when the control is drawn smaller.
4. **Show, then tell.** Icons and numbers first, one short line of text second. No paragraphs.
5. **Always know the next step.** Prices show what you are missing. Locked things say how to unlock them. Empty states point somewhere.
6. **Honest.** Real numbers from data, live odds, no fake timers, no pressure words.
7. **Works without chat.** Nothing depends on typing.

## 2. Tokens

All in `Config/Theme`. Never use a raw color, size or font in UI code.

- **Color roles**: `Paper` panel fill, `Sand` inset fill, `Mist` disabled fill, `Ink` text and outlines, `Shade` deepest tone, `Teal` primary action, `Coral` alerts and close, `Sun` cash, `Violet` gems and premium, `Mint` success and affordable, `Sky` info, `Warn` for warning fills, `Danger` for error marks and outlines (no text sits on it). `Teal`, `Coral`, `Sun`, `Violet` and `Mint` each have a `Deep` variant for the pressed state and the lower half of button gradients. Rarity colors come from `Config/Rarities`.
- **Text colors**: `Theme.TextOn[fill]` names the label color for each fill: `Ink` on the light fills and on the bright action fills, `TextOnDark` on the dark fills and on Violet. Other text colors on light fills: `InkSoft` for secondary text, `TextMuted` for captions and inactive tabs, `TextGood` for gains and affordable prices, `TextBad` for errors and "Need {amount} more". On a rarity color use that rarity's `TextOn`. To write a rarity's name in its own color use its `NameOnDark`, and only on an opaque `Ink` or `Shade` fill: those two are the dark fills it was checked on. It is never used on `InkSoft`, on Violet or on a see-through strip; there the name is written in the fill's `TextOn` beside a bar of the rarity color. `Theme.TextPairs` lists every text and fill pair the UI may use. The theme module hands out text colors only through three lookups, so a pair that was not checked cannot be built by accident: the pair lookup for `TextPairs`, a rarity's `TextOn` for its own fill, and a rarity's `NameOnDark` for `Ink` or `Shade`. `Scrim` is the dimmer behind a panel and never carries text.
- **Panels**: behind an open panel the world is dimmed by one full screen fill of `Scrim` at `Theme.ScrimTransparency`. The panel itself: fill `Paper`, `UICorner` `Radius.Large`, outline `Stroke.Regular` in `Ink`, a drop of `Shadow.OffsetY` in `Shade` at `Shadow.Transparency` (use the native `UIShadow` if it exists in this engine version, verified at build time; otherwise a second frame behind).
- **Buttons**: pill or `Radius.Medium`, fill the action color with a top to bottom gradient to its `Deep` variant, `Ink` outline, label in `Theme.TextOn` of the action color, Bold or ExtraBold at `Label` size or larger. Disabled: `Mist` fill, `TextMuted` label, no shadow. Chips and tags that carry small text use a flat fill, never a gradient, and use `VioletDeep` where a button would use Violet.
- **Type**: `Font.Family` (verify it loads with `Font.fromName`; use `Font.Fallback` if not; both are font family names). Display and numbers in ExtraBold or Bold, body in Medium. Sizes from `Theme.TextSize`. Text never scales below `Caption`. No text stroke except on world labels over 3D.
- **Spacing**: only the values in `Theme.Space`.
- **Scale**: one `UIScale` per ScreenGui: `clamp(viewportHeight / Layout.ReferenceHeight, Layout.MinScale, Layout.MaxScale)`, recomputed on viewport change. Respect safe areas with `ScreenInsets` set for device safe insets, and keep `Layout.HudMargin` from every edge.
- **Motion** (`Theme.Motion`): presses scale to `PressScale` and back with a spring; hovers scale to `HoverScale`; panels rise 24 pixels and fade in over `Base`, leave over `Fast`; rewards pop with an overshoot to `PopOvershoot`. Nothing blocks input for more than `Slow`. The Reduce Motion setting turns springs into fades.
- **Sound**: every press, open, close, tab change, error and reward has a sound (`05-ART-DIRECTION.md` section 13).
- **Copy from Config**: names and lines that players read live in Config, and any number inside them is a `{placeholder}`, never a typed digit. Build `Shared/Copy.luau`:
  - `Copy.fill(text, fill, row)` replaces each `{name}` using `fill[name] = { From = "<path>", As = "<kind>" }`. A row's fill table is its `Fill` field.
  - `From` is a path split on dots. The first part is a Config module name (`Balance.VipCashBonus`, `Roles.ById.courier.Perks.DeliveryPayBonus`) or `Self`, which means the row the text lives in (`Self.Payload.Minutes`).
  - `As` is `number` (the default), `percent` (times 100), `inverse` (1 divided by it), `div60` or `div3600`.
  - The result is rounded to two decimals with `math.floor(x * 100 + 0.5) / 100` and shown without trailing zeros.
  - Quest text uses `{n}`, filled by the caller with the target for the player's tier.
  - Reference results: `copyFill` and `fillNumber` in `data/test-vectors.json`. A `copyFill` case names the Config `module`, the `row` id, the `field`, and an `index`: 0 when the field is one string, or the position in the list, counted from 1, when the field is a list (the membership's `Benefits`). `template` is the stored text and `text` is the result.
  - Fields that follow this rule: `Name` and `Description` of passes and products, `Description` of badges, `PerkText` of roles, `Effect` of weather, `Summary` of city events, `Benefits` of the membership.

## 3. Components (build once in `src/replicated/Client/UI/Components`)

| Component | Notes |
|---|---|
| `Panel` | Header (glyph, title, close), optional tabs, scrolling body, optional footer. Sheet on phones (full height, side margins), centered card on larger screens up to `Layout.PanelMaxWidth` by `PanelMaxHeight` |
| `Button` | Variants: primary (Teal), buy with cash (Mint), buy with gems (Violet), premium (Sun), danger (Coral), ghost. States: idle, hover, pressed, disabled, busy |
| `PriceTag` | Currency glyph and formatted number. Turns `TextBad` and shows "Need {amount} more" when unaffordable |
| `Card` | Item tile: preview, name, one stat line, rarity bar, state badge (Owned, Equipped, Locked, New) |
| `Tabs`, `Segmented` | Underline tabs for sections, segmented control for filters |
| `ProgressBar`, `Ring` | With label and a soft shine sweep on change |
| `Toast` | Bottom center stack, at most `Theme.ToastMaxVisible`, `Theme.ToastSeconds` each |
| `Banner` | Top center, for events and rare notices |
| `Modal` | Confirm with a clear primary and a ghost cancel. Destructive confirms use hold to confirm |
| `Tooltip` | Hover on PC, press and hold on touch |
| `Glyph` | Code drawn icon by name (section 4) |
| `Viewport3D` | A `ViewportFrame` that shows a pet, car or home model slowly turning |
| `Badge` | Red dot or count on buttons |
| `Stat` | Label and value pair with an optional delta arrow |
| `OddsTable` | Rows of pet, rarity color, percent; finish and size chances; the "Chances are rounded." line |
| `Countdown` | Shows a real time from the server clock. Never restarts by itself |

Every component supports gamepad selection and has a visible focus ring.

## 4. Glyphs

Icons are drawn in code from rounded frames, circles and rotated bars on a 24 unit grid, single color with the same stroke weight, so they stay crisp at any size and need no uploads. Build `Glyph.new(name, size, color)`.

Required names: `coin, gem, token, paw, egg, car, home, book, scroll, cart, grid, pin, swap, trophy, gear, gift, clock, lock, unlock, shield, star, bolt, heart, check, close, plus, minus, arrow_left, arrow_right, arrow_up, arrow_down, info, key, crown, flame, sparkle, gauge, trunk, backpack, shoe, mallet, camera, music, speaker, bell, flag, parcel, taxi, badge, mask, wrench, hanger, people, potion, calendar, hourglass, eye, moon, sun, rain, alert, play, pause, search, filter, sort, exit, wave, laugh, thumbs_up, question, sorry`.

Capture a contact sheet of all glyphs at 24, 48 and 96 pixels and judge it (`13-QUALITY-BAR.md`).

## 5. The HUD

Regions at the reference size. On phones the same regions shrink by the UI scale; nothing moves between regions. Boards 02 and 03 show them.

| Region | Content |
|---|---|
| Top left corner | Roblox's own buttons. Nothing of ours goes here |
| Left middle | **Wallet**: cash pill (coin glyph, amount, income per second under it), gem pill. Tapping the plus on the cash pill opens the Shop on the Cash tab. Below: the **Next goal** chip (glyph, "Next: {thing} {price}", a thin progress bar toward affording it; tap to set a map marker) |
| Top center | **Event strip**: zone name on entering a zone (2 seconds); a chip counting down to the next city event during its warning; the active event's objective line; a feed of server notices (rare hatches, Golden nests, snatches), two lines at most, never wider than the gap between the wallet and the rail |
| Top right | **Rail**: a row of five round buttons, Menu, Pets, Garage, Quests, Shop, each with a badge. The Shop button never pulses or shakes. Under the rail the **Minimap**: round, north up, with the day and night ring around it. Dots: your home, your car, friends, markers, stations, unlocked habitats, event targets. Beside or under it up to four **boost chips** with real timers |
| Bottom center | **Interaction prompt** (a pill: key or tap glyph and verb, with a hold ring when holding is needed). Above it the **carry strip** (egg icons in hand, trunk count) and the **tracker** for a job, race or event (objective, timer, progress) |
| Bottom left | On PC and console: quick buttons Bonk, Valet, Go Home, Gate Lock (on your plot), each with a cooldown ring and its key hint. On touch this area belongs to the thumbstick and stays clear |
| Bottom right | On touch: Bonk beside the jump button, with Valet, Go Home and Gate Lock on an arc above and to the left of it. On PC and console this corner stays empty |

Check at build time where the Roblox top bar buttons, the default touch thumbstick and the jump button sit in this engine version, and what the device safe insets are on a phone with a notch. Keep clear of all of them.

**Driving HUD** replaces the on foot buttons while seated:

- A speedometer (arc gauge with MPH, top speed tick, class letter), a nitro bar, trunk count, an Exit button.
- Touch: steer left and right pads at bottom left, Gas and Brake at bottom right, Nitro and Handbrake above them. The thumbstick is hidden while driving.
- Keys and pad are in section 9.

**World UI**:

- Nameplates: name, role glyph and color, title, a small crown for VIP, a key for members. Residents show "Resident".
- Over showcase stands: pet name, the rarity's name beside a bar of its color, income per second, a lock glyph when safe. Over incubators: a ring and time left. Over nests: nothing; the egg is the signal.
- District signs at habitat entrances: a `Paper` panel with the district name, egg picture, "Sprint {n} recommended", and your Sprint level in `TextGood` when it is enough and `TextBad` when it is not.
- A label that floats over the world with no panel of its own sits on a `Shade` strip (section 10).
- Speed Gate sign: "Needs a {speed} MPH car" and Rank if any, then "Your best: {speed} MPH", then a pointer to Bayline Motors.
- Prefer `SurfaceGui` on parts for world labels. Use `BillboardGui` only for nameplates and floating numbers.

## 6. Screens

Every screen is a `Panel`. Opening one closes any other. Escape, B on a pad and the close button close it. Listed with its purpose, layout and special states.

1. **Menu** (rail button, Tab). A four by four grid of app tiles with glyph and label: Pets, Eggs, Garage, Home, Index, Quests, Bay Pass, Shop, Roles, Jobs, Map, Trade, Leaderboards, Rewards, Settings, Photo. Badges mirror each screen's state.
2. **Pets** (B). Tabs: Home, Storage, Followers.
   - Home: a top down sketch of your slots: showcase stands in a row with a "can be snatched" tag, interior slots in a grid. Tap a slot to place, swap or remove. Summary bar: income per second, slots used.
   - Storage: a card grid with sort (income, rarity, newest) and filter (district, finish). Selecting cards enables Place, Sell, Fuse (when `Finishes.FuseCount` matching cards are selected, shows the result), Favorite.
   - Followers: pick who walks with you.
   - A pet's detail sheet: turning model, name, rarity, finish, size, auras, income now, "Earns more once you reach {district}" when capped, origin, flags (Bonded, cannot be snatched, cannot be traded and why).
3. **Eggs**. Incubators row with rings and a Hatch Now button when the product is available; inventory grid by egg with counts; each egg card has **Details** (the `OddsTable`), Incubate, Sell. Toggles: Auto incubate, Auto hatch. For a restricted player, an egg bought with Robux shows a lock and the line "This egg cannot be hatched here." in place of Incubate (`03-GAME-DESIGN.md` section 8).
4. **Garage** (G). Your cars as cards: stats as bars, trunk, seats. Actions: Set active, Valet, Customize (opens Tune if at the Tune Shop, otherwise says where). A "Best: {speed} MPH" line and the next Speed Gate it would open.
5. **Dealership** (at Bayline Motors). Class tabs D to X and a Premium tab. A large turning model, stat bars compared with your best car, price, what it unlocks ("Opens Uptown Hills"), Buy. Owned cars are marked. Premium cars show their source and open the matching Shop item.
6. **Tune** (at the Tune Shop, in your car). Paint swatches, finish, rims, underglow, horn (with a preview), nitro trail. The car updates live. Gem prices on locked items.
7. **Home** (the home sign or the Menu). Current tier with stats; the next tier with its changes highlighted and its price or Rank need; Upgrade. Tabs: Paint (wall and trim swatches), Decor (themes), Gate Lock (state, upgrades).
8. **Egg Lab** (at the counter). The upgrades as rows: glyph, name, current value, next value, price, Buy. A Sell eggs tab. A restricted player does not see the rows flagged `IsPaidRandomModifier` (`09-MONETIZATION.md` section 4).
9. **Gym** (at the desk). Treadmill tiers as rows with XP per second and price. Your Sprint level, walk speed, progress to the next level, and the Sprint each district recommends.
10. **Index**. District pages as tabs with a count; a grid of pets, discovered ones in color with name and rarity, others as silhouettes with the rarity bar. A milestone track along the top with claim buttons. A Specials page.
11. **Quests** (J). Daily and Weekly tabs, each quest a row with progress and Claim; time to reset from the server clock.
12. **Bay Pass**. A horizontal track of tiers, free row above, premium row below, your XP bar, Claim buttons, the premium unlock button. A countdown only if the season has a real end. A `tokens` or `potion_luck` reward on a tier that was added by the tier skip waits for its XP and says "Earn {xp} more XP to collect" (`09-MONETIZATION.md` section 5).
13. **Shop** (P). Tabs: Featured, Passes, Boosts, Eggs, Cash, Membership. Rules in `09-MONETIZATION.md`. Cards show a picture, a one line description from Config, and a price button. Paid eggs always show Details before purchase.
14. **Rewards**. Daily ladder (seven tiles, today highlighted, Claim), playtime gifts (a row of chests with times), codes entry.
15. **Rank**. Your Rank and title, the next Rank's gains, two columns "You keep" and "You release" with counts and the gems you will get, the cost, a hold to confirm button. The luck gain is one of the lines; a restricted player is not shown it, because `Rank.LuckIsPaidRandomModifier` is set (`09-MONETIZATION.md` section 4).
16. **Roles**. Seven role cards with perk line, vehicle, mastery progress and pet. Select, with the cooldown shown.
17. **Jobs**. The four jobs with pay per task at your Reach, your streak, Start or Quit.
18. **Map** (M). The full city with districts, lock states and requirements, stations (tap to fast travel if owned), race starts with your medal, job points, your home, markers. Tap anywhere to set a marker.
19. **Trade**. A request sheet (player list with status), then the trade window: two columns, your storage below, Ready, the countdown, Cancel. Reasons a pet cannot be added are shown on the card.
20. **Leaderboards**. The boards in `Config/Stats.Leaderboards`. Server and global tabs.
21. **Settings**. Music, effects, Reduce Motion, camera shake, Auto incubate, Auto hatch, trade requests (everyone, friends, off), snatch alerts, show other players' followers, left handed touch layout, title picker, tutorial guide on or off, graphics hint, controls list, credits, codes, and for admins an Admin button that opens screen 23. Credits shows the lines of `Game.Credits` and nothing else: never a track title or an asset name from `Config/Audio`, which the copy audit does not read.
22. **Outfits** (at Thread). Categories from the Roblox catalog, try on, buy through the Roblox prompt, five saved outfit slots. Verify the catalog and purchase APIs at build time; if the catalog search is not available in this place, ship saved outfits only and log it.
23. **Admin** (admins only, F8). `10-LIVE-OPS.md`.

Popovers and overlays:

- **Hatch reveal.** The camera stays on the player. A card slides up: the egg wobbles and cracks with light in the rarity color, bursts, the pet pops in turning, then name, rarity banner, finish and size tags, "New" if it is new, income per second. Tap to continue after 0.6 seconds; the whole thing is under 2.5 seconds for Common and up to 4 seconds for Legendary and above. Legendary and above also show a server notice.
- **Welcome Back.** Cash earned while away, time away, the cap, Claim. If rewarded ads are enabled and available for this player, a second button "Watch to double".
- **Snatch alert.** A coral banner with an arrow pointing to the carrier and the pet's picture.
- **Toasts.** One line, a glyph, `Theme.ToastSeconds`, at most `Theme.ToastMaxVisible` at once.
- **Tutorial guide.** One line at the bottom center and a checklist of three items at the top left of the bottom center block. A soft arrow and dotted path in the world.
- **Photo mode.** Hides the HUD, frees the camera within 60 studs, depth of field slider, time of day stays real.
- **Loading.** The name, a turning egg, three rotating tips from `Game.LoadingTips`. Never waits on streamed map parts.
- **What is new.** The newest entry of `Config/News`, shown once per player per `Version`.

Empty states (examples of the voice):

- Pets, none: "No pets yet. Grab an egg at the Lily Pond."
- Storage full: "Storage is full. Sell, fuse or place a pet."
- Trade, nobody: "Nobody here can trade right now."
- Quests done: "All done. New quests at reset."

## 7. Purchase surfaces

- A purchase always starts from a card the player tapped. The game never opens a Roblox purchase prompt by itself.
- No pop up offers on join, on death or in the middle of play. The Starter Pack appears as a card in Shop, Featured, and as a small tag on the Shop button once, after the tutorial ends. No countdown on it.
- Prices on buttons come from `MarketplaceService` at runtime. While `Monetization.Enabled` is false, or an id is zero, the button reads "Coming soon" and is disabled.
- Full rules: `09-MONETIZATION.md`.

## 8. Feedback rules

- Cash gained: coins fly from the source to the wallet, the amount counts up, a tick sound. Batches under 0.5 seconds merge.
- Not enough: the price tag shakes once, turns `TextBad`, says how much more. No modal.
- Success: a pop, a sparkle, a short line.
- Holds show a ring that fills; releasing early empties it.
- Cooldowns show a ring that drains and the seconds left.
- Anything that waits on the server shows the busy state within 150 ms and never locks the screen for more than `Theme.RequestTimeoutSeconds`; after that it fails with a clear line and can be retried.

## 9. Input

Use the Input Action System (verify the API at build time), with one context for on foot, one for driving and one for menus.

| Action | Keyboard and mouse | Gamepad | Touch |
|---|---|---|---|
| Interact, hold where needed | E | X | Prompt pill |
| Bonk | Q or left click with no menu open | RB | Bonk button |
| Enter or exit car | F | Y | Prompt or Exit button |
| Gas, brake and reverse | W, S | RT, LT | Gas, Brake |
| Steer | A, D | Left stick | Steer pads |
| Nitro | Left Shift | A | Nitro |
| Handbrake | Space | B | Handbrake |
| Horn | T | Left stick press | Tap the speedometer |
| Menu | Tab | Start | Rail |
| Map | M | Back | Menu tile |
| Pets, Garage, Quests, Shop | B, G, J, P | D pad | Rail |
| Go Home, Valet, Gate Lock | H, V, L | D pad hold | Buttons |
| Close | Escape | B | Close button |
| Emote wheel and reactions | Period | Right stick press | Roblox default |

Emotes use Roblox's own emote system. Add a reaction wheel with one slot for each entry of `Theme.Reactions`: glyph bubbles that show above the head for `Theme.ReactionSeconds`. Icons only, no text.

Nitro is on Left Shift, so the engine's Shift Lock is switched off (`StarterPlayer.EnableMouseLockOption = false`, `11-ARCHITECTURE.md` section 14). Nothing else may be bound to Shift.

## 10. Accessibility and comfort

- Contrast, measured the WCAG way (`contrastRatio` in the test vectors):
  - Small text, which is anything below `Label` size or lighter than Bold: at least `Theme.ContrastMinSmall` to 1 against its fill.
  - Large text, which is Bold or ExtraBold at `Label` size and up: at least `Theme.ContrastMinLarge` to 1.
  - Over a gradient, both ends count. That is why button labels are large and bold, and why small text never sits on a gradient.
  - Text over the 3D world sits on a `Shade` strip no more transparent than `Theme.TextStripTransparency`. It uses only the text colors `Theme.TextPairs` lists on `Shade`. Its contrast is measured at the worst case: against the strip at that transparency blended over `Paper` (`blend` in the test vectors), where it must still meet the small text minimum.
  - No text sits on the scrim. `Theme.ScrimTransparency` is for the dimmer behind a panel only.
  - Every pair in `Theme.TextPairs` meets its minimum (`Small = true` pairs the small one), and so does every rarity's `NameOnDark` on `Ink` and on `Shade`. Disabled controls are exempt. A script checks all of it (`14-BUILD-ORDER.md` Phase 16).
- Rarity is never shown by color alone: every rarity also shows its name.
- Reduce Motion and camera shake settings. No flashing faster than three times a second.
- Subtitles are not needed: nothing is spoken.
- Left handed option on touch: mirrors the action cluster and the rail.
- All timers come from the server clock so they are right after a reconnect.

## 11. What to capture

For every screen and overlay in section 6 and the HUD in every state (on foot, carrying, driving, in a job, in a race, during an event, on your plot):

- Phone landscape (844 by 390), tablet (1180 by 820), desktop (1920 by 1080). Use the `rbx-device-simulator-lua` skill of the Studio tools, or the fallback in `14-BUILD-ORDER.md`.
- Judge each against section 7 of `13-QUALITY-BAR.md` and record the verdict.
