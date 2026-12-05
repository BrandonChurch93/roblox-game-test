# 01 · Product

## Name

- Working title: **Hatch Bay**. One constant: `Config/Game.Name`. Never write the name as a string anywhere else.
- Listing title: `Game.Name`, an egg emoji, then `Game.ListingTagline`. Tagline for the description: `Game.Tagline`. Brandon types the listing; nothing in the game shows it.
- The name is a placeholder Brandon may change. Nothing in code, UI layout or art may depend on its length beyond one line of up to 20 characters.

## One line

Race across a sunny coastal city to grab rare eggs, hatch pets that make you rich, and build the best home on the block.

## Why this game (short version; `02-RESEARCH.md` has the evidence)

- The top of the Roblox charts in December 2026 is pets and city life: a pet collecting role play game, an egg stealing collector, and a city role play sandbox all sit in the top five.
- Pure role play sandboxes need a crowd to be fun, and a new game has no crowd. Hatch Bay gives a solo player goals from the first minute and lets NPC residents, guardians, traffic and events carry the world until real neighbors arrive.
- So Hatch Bay joins the three: the proven grab, hatch, earn, upgrade loop; a real city with homes, cars, roles and jobs; and visible status that neighbors can see and snatch.

## Audience

- Core: ages 9 to 15, on phones and tablets first, then PC and console.
- Also welcome: younger players with a parent, and adults who like collection and driving games.
- Content target: rated **Mild or lower** in the Roblox content questionnaire, so it can reach Kids and Select accounts. `03-GAME-DESIGN.md` lists what that rules out.
- Many players cannot use chat with each other. Everything must be understandable and fun with zero typed chat.

## Pillars (use these to settle any design question the kit does not answer)

1. **The city is the toy.** Driving feels good in the first ten seconds. The world is beautiful, readable and alive.
2. **Every session ends richer.** Pets earn while you play and while you are away. There is always a next thing within reach.
3. **Rare things are seen.** Showcase stands, followers, cars and homes put status where neighbors look.
4. **Friendly rivalry.** Races to rare eggs, snatches and bonks create stories. Nobody is ever hurt, humiliated or locked out of playing.
5. **Fair money.** Nothing sold is needed to finish the game. Everything sold says exactly what it does. Odds are always shown. No fake timers.
6. **Always something happening.** Day turns to night, weather rolls in, a city event starts every few minutes.
7. **Premium craft.** Fewer things done beautifully. Consistent style, calm UI, satisfying motion and sound.

## The player journey

| When | What the player does | What they feel |
|---|---|---|
| 0:00 to 0:10 | Lands on their own plot, sees their bungalow and the park across the street | "This is mine" |
| 0:10 to 0:45 | Follows the marker to the Lily Pond, grabs an egg, Mama Goose honks and chases, runs home | Thrill, a laugh |
| 0:45 to 1:30 | Egg hatches at once (first one is instant), pet lands in a slot, cash ticks up | Reward, ownership |
| 1:30 to 4:00 | Grabs more eggs, fills slots, gets the free Bean car, drives around the Loop | Mastery, freedom |
| 4:00 to 15:00 | Trains Sprint at the gym, reaches Boardwalk Beach, buys the Beach Cottage, a first job or race | Growth, variety |
| 15:00 to 60:00 | Harbor, Downtown, first showcase pet, first snatch or bonk, first city event, first Rare or Epic | Rivalry, surprise |
| Hour 1 to 3 | Buys a Class B car, opens Uptown Hills, ranks up for the first time, daily and Bay Pass goals appear | Long goals |
| Day 2 to 7 | Welcome Back earnings, daily streak, new districts, Index milestones, roles mastered, trading | Habit |
| Week 2 on | Ember Isle, Cloud Garden, Rainbow pets, top homes, high Ranks, leaderboards, seasonal events | Status |

Measurable targets for the first session, in seconds from spawn, are in `Balance.FirstSession` and are checked in `15-QA-GAUNTLET.md` with the playtest bot:

- `EggInHandSeconds`: an egg in hand.
- `FirstPetEarningSeconds`: the first pet earning.
- `DrivingSeconds`: driving a car.
- `SecondDistrictSeconds`: the second district reached.

## What Hatch Bay is not

- Not a social hangout. It is a role play and collection game. The words hangout, vibe and chill never appear.
- Not a clone. No "Steal a" title, no meme characters from other games, no copied UI. The loop is a genre; the world, pets, names, UI and rules here are original.
- Not pay to win at the top. The fastest car that opens Cloud Garden and every district pet can only be earned by playing.
- Not a place for private rooms. Homes have a living room, a pet lounge, a trophy wall and a garage. No bedrooms, no bathrooms.
- No bars, clubs or alcohol. No romance mechanics. No free drawing or typing shown to others. No guns.

## Copy voice

- Calm, clear, a little playful. A friendly city guide, not a hype announcer.
- Short sentences in the present tense. The player is "you".
- No exclamation points and no em dashes, anywhere a player can read.
- Name things once and keep the name (see the vocabulary in `00-README.md`).
- Examples of the voice:
  - Prompt: "Grab egg"
  - Toast: "Mama Goose is chasing you. Run home."
  - Reveal: "New pet · Golden Goose · Legendary"
  - Shop line: "Double Cash. Your pets and jobs earn 2 times as much."
  - Error: "Not enough cash. You need $1.2K more."
  - Rare notice: "A Golden Tide Egg is at the Tide Pools"
- Numbers always use the game's number format (`07-ECONOMY.md`).

## Platforms and input

- Phone and tablet touch, keyboard and mouse, gamepad. All three are first class and tested.
- One hand friendly on phones where possible: big targets, bottom reach for actions.
- Server size: `Config/Game.MaxPlayers` (12). One home plot per player.
