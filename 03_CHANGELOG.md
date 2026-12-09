# CHANGELOG — decisions with reasoning, newest first

## 2026-12-09 — S002: sprig arrival (v0.2.0)

- **Settle, don't jitter.** A follower now slows over the last metre before its slot (`arrive_radius` 1.0, down to
  `arrive_min` 0.3 of its pace) instead of arriving at full speed and shuffling about the slot. Catch-up pace far
  away is untouched. Numbers in `content/world.json`.
- **Rest reads as alive.** `SquadSystem.glance` gives a sprig at rest a slow look to one side and back (about 1.6 s in
  each 7 s, phased per sprig so they never glance in step); the view adds it to facing and a 2.5% breath to height.
  Sim-side, pure, no randomness.
- Tests: `test_arrival.gd` (slows in the last stretch and stands still; glance bounded, rare, per sprig).
- Why now: S002 was the topmost open roadmap step. Roadmap ticked.

**Gate.** import, check, 136 tests, nineteen shots read. Run on Godot 4.8 beta 1; its `_console.exe` wrapper fails
here (error 193), so the gate was run with `GODOT` pointing at the main exe.
**Not hand-played.**

## 2026-11-14 — S000l: the owner pass, what was left

- **Role lines.** Each sprig type's chip now says what it is for in plain words ("hits hard · fire-proof",
  "smashes · crush-proof · stab-proof"), with its description as a tooltip. No icon art: a line of words.
- **Sprig levels.** Sprigs earn experience by doing (a slap is 1, a hand on a load that gets home is 3), a level per
  25, up to 5; each level above the first adds 4% to damage and carry speed. Saved per sprig (`xp`). The Squad tab shows
  each type's highest level.
- **Bosses return.** A felled boss comes back five days later, a level higher than the last time, as a bounty boss
  (the prize it guarded was taken). Journal, new Bounties tab: every boss found, its level, what it guards or pays,
  and when it returns.
- **Personal bests.** Nights in a row with nothing lost (now and best) and the highest gnome level, in the Record tab.
- **Save v6** (`bosses`, `records`), idempotent migration, golden `save-v6.json`.
- **Far zones run cheap.** A sleeping or ambling beast more than 110 m from him is stepped every sixth tick with six
  ticks' time; anything near him, anything awake, and every night creature runs every tick. Test: a far roamer still ambles.

**Gate.** import, check, 134 tests, nineteen shots read (new: journal).
**Still not built.** Sound; icon art for roles. Nothing hand-played.

## 2026-11-13 — S000k: growth, a living field, height and weather (owner pass, batches B to D)

Continuing the plan he approved. Built and gated; what is not built is named at the end.

- **Builders and the camp level.** Idle sprigs inside the ring now fetch stalk bundles on their own
  (up to 16 m) and mend hurt posts (4 health a second each). The camp has a level, 1 to 4: a level per
  three posts raised plus one for a well-fed hearth; each level past the first widens the safe ring a metre.
- **The gnome grows.** XP by doing (felling beasts, bringing loads home, raising posts; bosses pay four
  times), levels at 30 x level^1.4, a point per level to spend on Vigor (+10 health), Edge (+10% sword
  damage) or Stride (+4% pace), ten each. Journal, Gnome tab. Save v5 (`gnome`), idempotent migration,
  golden `save-v5.json`.
- **Sprig personalities.** Each sprig has one fixed trait: Brave (+15% damage), Keen (+12% carry speed),
  Sturdy (survives the first deadly blow), Cheery (+6% walk speed). Saved per sprig; the Squad tab counts them.
  Beast tests pin sprigs to no trait so their counts stay the beast's doing.
- **Wandering, and nobody stays put.** Hogs, toads and puffs roam now, and every roamer moves house every
  70 to 160 s (a leap of 14 to 36 m, never into the Hold's ring), so the field drifts.
- **Climate natives.** Rime Hog and Glacier Shellback (snow), Dune Mole and Dust Toad (sand), Spore Puff and
  Canopy Hog (jungle), three of each by default, placed only where their climate runs deep (0.6 or more).
- **Bosses with a purpose and a level.** Each arena's boss is a guardian (its Heartroot and relic stay
  locked until it falls; sprigs will not lift them) or a bounty (the Hollow Queen pays 300 x level value and
  6 x level seeds). Level is 2 plus a level per 120 m from the Hold; health scales 30% a level and the
  damage it deals 15% a level. The boss bar and the arena message say which.
- **A night roster.** Stalkers always; Gloom Moths from night 4 (fast, fragile); Husks from night 7 (slow,
  armoured in front, chew a post three times as fast). Counts grow with the day. The dusk line, the
  Journal and the spawn all use one function (`raid_mix`).
- **Height.** Broad highlands add up to 19 m of hill (the highest point in a seed is about 21 m) and sink
  a few valleys; slopes stay walkable (the test caps them). Aerial perspective is up, so the far hills read
  as layers of haze. The ground is now zones of 80 m, each its own mesh with a 330 m draw distance and a
  fade, so only what is in view is drawn.
- **A low follow camera.** B toggles a camera behind him (pitch 14, close) that swings round as he turns; the
  orbit pitch floor drops from 22 to 8 degrees.
- **Combo, roll and weather.** Three sword swings inside 0.55 s each: the third is a Finisher (wider arc,
  longer reach, 1.6 times the damage, harder hit-stop and shake, bigger sparks). Ctrl rolls him in the
  direction of travel (0.32 s, 10.5 m/s, nothing hits him, 0.9 s cooldown, a tumble animation). Weather is
  the day's, from the seed and the day: clear, rain (Embers 10% slower, Tide 8% faster, rain falls, the light
  dims) or fog (beasts notice from 30% nearer, denser haze); the first day is always fair.
- **Splat and splash.** Ground stains that fade (crater from a stomp or eruption, scorch from breath,
  a dark mark where a beast fell, in its own colour), a splash where a sprig drowns. 28 stains pooled.

**Gate.** import, check, 128 tests (was 111), eighteen shots read (new: hills).

**Not built.** Role icons over sprigs (the Journal's Squad tab explains the roles; the chip is just a count); sprig
levels (traits only); a bounty board and personal bests in the Journal; boss respawn after five days; the
simulation does not yet slow down far zones (the zones are for drawing only); sound. Nothing is hand-played.

## 2026-11-13 — S000j: the owner pass, batch A (character, home screen, Journal, overlays)

After the grilling (every recommendation accepted) he said do it all. Batch A is built; batches B
(roles, builders, levels), C (roaming, climate fauna, bosses with a purpose, night roster) and D
(elevation, zones, follow camera, splat and splash, combos, dodge, weather effects) are open.

- **The gnome has character.** The sword rides sheathed on his back and comes out (blade appears
  in the hand, the back sword vanishes) when a hostile beast that means it is within 10 m or he
  strikes; it goes away 4 s after the last threat. While it is away he is goofy: a bigger bounce,
  a waddle, a wider stride, arms swinging free, a floppier cap. In a fight the goofiness fades to
  the weighted run. Standing still he scratches his beard, checks his cap, yawns and stretches, or
  shifts foot to foot, a new one every five seconds. Reduced motion turns it off.
- **Sprigs have quirks.** In the shader, a free standing sprig looks about, hops or stretches up,
  each on its own clock and with its own habit.
- **The home screen.** The title floats over the world of his latest save (or a fixed showcase
  world), never stepped, while the camera drifts slowly round the Hold and the light drifts
  through the day. The world names are hidden behind it. Starting a game resets the camera.
- **Overlays.** The key hints are gone from the screen (a small "J Journal" stays). The top-left
  panel is a sun and moon dial with the day number (no bars, no digits). Health shows only when he
  is hurt, was hit lately or a beast is near, and fades out after. The Hold total panel is gone from
  the screen. The type chips say only how many are with you.
- **The Journal (J), and a Tutorial item.** Tabs: Controls (the key legend), Hold (everything that
  left the screen), Squad (each type: with you, in the field, inside, and what it does), Tonight
  (what the dusk brings), Record. Opened from the title ("Tutorial"), the pause menu ("Journal",
  "Tutorial") or J; it holds the world still. The pause menu's inline control list moved here.
- **Radar and routes (earlier in the session).** Carry route lines removed; every sprig is on the
  minimap, the ones left standing dim and ringed.

**Not done, by design of the pass.** B, C, D above. Nothing here is hand-played; shots read: village,
forest, swing, whistle, desktop, title.

## 2026-11-13 — S000i: unstick, the night made visible, feel, legibility, the village begun (owner-present session)

His ask: do all of it. Done below; what is not done is named.

- **Followers find their way out** (`squad_system.gd`). A follower that makes no headway toward a far
  slot probes wider and wider headings until it does, and goes back to the straight line once the
  way ahead is open. No route is planned. Test: a sprig in a three-walled cup of stones with the
  gnome behind the back wall comes out and reaches him. (The harness still keeps clear of pot loads.)
- **S008, the night made visible.** The dusk warning now says how many stalkers are coming
  ("about 2 stalkers tonight", the raid size, told before it comes). The Hold's ring, safe ring
  and cairn light brighten as the dark comes on. Stalker eyes are bigger and hotter.
- **S003, S004.** The throw mark turns amber when the sprig would land on a beast, a load or a gate.
  The whistle ring breathes while held, and each sprig it calls flashes in a wave rolling out by
  distance from him. Input is unchanged (Space still throws on press and repeats on hold).
- **S005, S006 (part).** A load being lifted shows its strength against its weight ("3 / 6", green
  once it moves) and a faint line along the route home. A sleeping beast that wakes stretches and
  shakes. Not done: the mouth opening through the telegraph and the shake's flung arcs.
- **The village, stage one (S010b, S010c, save v4).** Eight post sites ring the Hold. Stalk bundles
  appear near it every 40 s (up to 3 loose) and idle sprigs carry them: three raise a post, which
  becomes an obstacle (and the navmesh follows); with every post up, bundles feed the hearth as
  kindling. A fed hearth burns down at night and widens the safe ring by up to 2.5 m; the cairn
  light follows its fuel. Stalkers that reach a post chew it (9 per second against 60); a chewed post
  becomes a site again and the morning line counts the posts lost. Save v4 adds `village` (posts and
  fuel) with an idempotent migration and a golden fixture (`save-v4.json`). Nine tests.
- **Not done:** S010d (idle sprigs taking village jobs by themselves), S010e's hearth-snuffing, S010f
  (the hut). Stage two. Nothing here is hand-played; the village shot was read, the loop was not walked.

**Gate.** import, check, 111 tests (was 101), seventeen shots read (new: village).

## 2026-11-13 — S000h: weight, motion and a playtest harness (owner-present session)

His ask: continue on graphics, the player's and the beasts' motion, the physics, fixing bugs, a
big push shaped by how he plays (weighted ability combat, visible damage math, min-maxing, wants
a grounded read over cute). Also closes roadmap S001, S007 and S009, which this work covers.

- **He has weight.** The sim keeps his velocity now (`knight.vel`, not saved): he accelerates
  into a walk (46 m/s squared), coasts a step when the key comes up (60 m/s squared), slows to 0.55
  while swinging and steps 4.2 m/s into the cut (all in `content/world.json`, `knight`). He
  slides along a stone rather than pushing into it, and a click-walk eases off over the last
  metre. Five tests: ramp, coast, lunge, stone, determinism.
- **A rebuilt gnome animation** (`knight_view.gd`), driven by that velocity: leans into a run and
  banks into a turn; strides at the pace he really travels with a dust puff on each footfall;
  the shield arm swings against the stride; the head turns on its own pivot and he glances about
  when he stands; the cap and the beard follow through on springs (they overshoot, then settle);
  a breath at rest. The swing coils back, cuts fast, follows through, with the body twisting
  and a trail of light hanging in the air where the blade passed. A hit on him rocks him back.
- **Hits have weight.** A landed sword blow holds the sim for 0.05 s (0.08 on a backstrike; the
  view shows the held state, no sliding), thumps the camera, and throws sparks; the beast
  flinches (squash and recoil, 0.2 s); numbers pop in and backstrikes and big hits print larger.
  The hold is the driver skipping sim steps, so the sim stays deterministic.
- **A camera with a body.** It leads along his run (up to 2.4 m, slow to build and to release),
  widens a touch at speed and when the squad strays, and shakes on trauma (hit on him, slams,
  eruptions, a felled beast near him), decaying fast. Reduced motion turns all of it off.
- **Impact FX.** Sparks, expanding shockwave rings for stomps and eruptions, dust kicked from
  the ground colour, a throw puff; pools are larger (48 puffs, was 12, and the oldest is reused
  instead of dropping the new one).
- **Look.** A cool-shadow, warm-highlight grade (a gradient LUT; subtle), a stronger sun in the
  haze, a soft vignette that deepens at night and a red edge that flashes when he is hit and
  pulses at low health (`screen_fx.gd`, between the world and the HUD), a thin rim of light on
  the gnome and every sprig so small bodies read on any ground, wind through the grass and the
  scatter (one shared gust rolling across the field, a flutter on top; roots stay planted), and
  sprigs lean into a run. The bottom-left log sits on a dark plate that fits its lines; white
  text had disappeared into bright grass, and the label was too short for six wrapped notes.
- **Bugs found and fixed.**
  - *The squad was shed on any long walk.* Sprigs walk 4.1 to 4.8 m/s, he walks 5.6, so a march
    of ~20 s left them past the 18 m leash and the leash dropped them all to idle. Followers
    now close a gap faster the farther behind they are (up to 1.8 times; `catch_up_*` in
    `squad`). Found by the new harness: the squad was 0 of 12 after one loop of the field.
  - Sprigs past 128 of one type would not draw; the cap is 256.
- **S001, the playtest harness** (`tests/unit/test_playtest.gd`, in the gate): a scripted run
  per seed (pluck, walk to a load, throw, wait, whistle, a long loop of the field with swings,
  stand still, dusk at the Hold) that fails on a NaN, a body outside the field, the gnome or a
  follower inside a stone, a sprig under the world, a squad shed on the march, or a follower
  stranded beside a standing gnome. Two seeds, about 20 s.
- **Known limits, logged, not fixed.** Followers steer in straight lines with no pathing, so a
  squad thrown into something concave (a tipped flower pot, a hollow log) cannot walk back out
  and is leashed to idle; the harness keeps clear of those loads. Sprigs thrown behind a closed
  gate cannot leave by design. (Workbench.)
- **Environment note.** This machine has no Godot 4.8 beta in `%USERPROFILE%\Tools` and its
  `Godot_v4.7.2-stable_win64_console.exe` wrapper fails with CreateProcess error 193, so the
  gate ran on 4.7.2 by pointing `GODOT` at `Godot_v4.7.2-stable_win64.exe`. Running the import
  with 4.7.2 rewrote the `addons/gut/**/*.import` files; those were reverted, not committed.

**Gate.** import, check, 101 tests (was 94), sixteen shots read (new: run, swing).

## 2026-10-20 — S000g: an open world with climates, campsites and bosses (owner-present session)

His asks: more nature, trees, logs to travel through, less grassland; the territories not laid
out in a circle, more map in any direction, optional campsites to move to, an open-world feel;
bosses like the real thing; sprigs that look and feel like his reference images; graphics
closer to them. Then, mid-session: no symmetry anywhere, and biomes that slowly turn into other
environments (arctic, desert, jungle) with their own conditions.

- **A bigger, unpatterned map.** 500 m across (was 320). Territories, three boss arenas and five
  campsites are scattered anywhere in the square with room between them; no ring, no even
  spacing, different every seed.
- **Climates.** Each world has a seeded cold direction and wet direction bent by slow noise:
  one side runs to arctic, the other to desert or jungle, through tens of metres of blend. Snow
  slows everything but Frost sprigs, sand everything but Embers, jungle undergrowth everything
  but Thorns; Moths fly over all of it. Each climate has its trouble (ice fields, hot vents,
  spore clouds, each with a pellet inside) and its look: snowy pines and ice crags; dunes,
  cacti, sandstone and the ribs of something huge you walk through; jungle trees with vines,
  giant leaves, mossy boulders. The air changes with it: pale haze and falling snow, warm dust,
  green damp and drifting spores. A banner says when he crosses into the snow, sand or jungle.
- **Temperate biomes.** Woodland (great trees, hollow logs you walk through, stumps,
  mushrooms), rocky country (crags, outcrops), marsh (pools with lilies, reeds), old garden
  (flower pots, some tipped over with a pellet inside; bricks; ruins), meadow (giant daisies).
  The terrain is coloured per vertex by biome and climate and shaded smooth.
- **Campsites.** Hold T at a camp's beacon for a second and the Hold moves there: shrines, safe
  ring, night raids and all. The origin is a camp too. Save schema v3 keeps which camp.
- **Bosses.** Thornback Behemoth (bites six, stomps, charges), Hollow Queen (burrows, bursts up,
  bites, stomps), Cinder Matriarch (stomps, breathes fire, charges), each in an arena with a
  relic and a Heartroot. Bosses try a list of moves in turn; the stomp is new (crushes all
  but Stone and Moth, throws riders off). A health bar shows while one fights nearby.
- **Sprigs** now have the genre's proportions: a teardrop head tapering into a long stem, big
  eyes, a slim body, thin limbs; Embers have a pointed nose, Sparks big ears.
- **Graphics.** Brighter sky and grass, a dense grass-and-clover carpet near the camera, softer
  far focus, smoother stones. Anything tall (crowns, logs, pots, crags) cuts a dithered window
  round the gnome so he never vanishes behind it.
- **Map.** The minimap now centres on him, shows 150 m round him tinted by biome and climate,
  and pins known camps, arenas and territories to its rim.

**Speed.** The bigger world first ran at 16 s to load and 11 ms per sim tick. Now: climate and
biome maps baked once per seed, heights baked to a 2 m grid after worldgen (0.8 µs a lookup,
was 32), the noise hash inlined, the spatial hash at 3 m with an early-out, obstacles indexed
incrementally, posy checks staggered. Worldgen about 2 s, sim about 3 ms a tick with a squad out.

**Gate.** import · check · 94 tests · fourteen shots read (new: forest, arctic, desert, jungle,
boss).

## 2026-10-16 — S000f: cuter sprigs, clear shrines, a freer camera, beasts, and more ground (owner-present session)

His asks, all in one session: cuter sprigs with leafier leaves; shrines at the Hold that say
which is which; zoom out farther; hold the middle mouse button to move the view; smoother day
and night; more terrain; more creatures with skills of their own.

- **Sprigs.** Bigger head, eyes with whites, pupils and a highlight, blush, a small smile, a
  blink on each sprig's own phase, a breath in the body. The leaf is a real leaf now: broad,
  pointed, folded on a dark midrib with faint veins, curling forward on a curved stem. The bud
  is a teardrop with two small leaves; the bloom has round petals.
- **Shrines.** The body is the type's colour, a coloured ring marks the ground, and an emblem of
  its own turns over the top: flame, block, bolt, drop, thorn star, wings, snowflake, acorn. A
  name with its inside count floats above, the same size on screen at any zoom.
- **Camera.** Zoom reaches 46 m (was 18), in steps that grow with distance. Holding the middle
  mouse button and dragging turns the view freely and tilts it. The cursor stays free.
- **Day and night.** The light was switching: at nightfall the darkness dropped from half back
  to zero and the sun jumped to the moon's angle. Now one darkness value runs over the whole
  cycle (dusk from 150 s before nightfall to 70 s after; dawn the same way), with a warm band
  through dusk and dawn and a light that slides from sun to moon. A test walks the whole cycle
  in half seconds and fails on any step over 0.01.
- **Beasts** (`enemies.json`, a new `attack` per row): Cinder Hog (breathes fire in a cone;
  Embers shrug it off), Mire Hog (the same with poison; the Fume Bog's new guardian), Pounce
  Toad (leaps onto where you stood, a warning ring shows the spot; Stone and Moth are not
  crushed), Shellback (armoured in front at 0.2, soft behind at 2.5; rushes in a line,
  trampling, then is dizzy), Gale Puff (blows sprigs back into whatever hazard it lives beside;
  Oaks are too heavy), Hollow Mole (a moving mound nothing can touch; comes up under you, eats
  three, then fights on the surface for seven seconds). Hogs live by the vents, toads by the
  pools, puffs beside either; 17 in the field at the start and a chance of one more each dawn.
  The first time each one winds up, the log says what it is and how to fight it.
- **Ground.** Ridges in the rough country; clover patches and worn earth in the colouring. Old
  stumps with roots, fallen branches, six ruins of columns and wall courses, giant mushroom
  clusters and giant daisy meadows (their tops dither away near the camera so they never hide
  him), and the small scatter now has tufts, ferns, clover and flowers. Stones vary in tone.

**Found and fixed: the sim's random stream rolled engine dice.** Inside `Rng`, a bare `randf()`
resolves to the engine's global function, not the class's own. `randi_range`, `randf_range`
and `pick_weighted` all did that, so they were never seeded. Few callers used them until now
(the dawn beetle count did). The new scenery leaned on them and same-seed worlds came out
different. Every internal draw now goes through `self`, and a regression test pins it.

Obstacles are bucketed on a 6 m grid (`SimWorld.obstacles_near`), so the extra scenery costs
the per-tick collision nothing: a point checks the handful near it, not all five hundred.

**Gate.** import · check · 87 tests · nine shots read (new: `latest-bestiary`, `latest-far`).

## 2026-10-16 — S000e: every type in the field (owner-present session)

He asked where the water sprigs were. Seven types were in `content/sprigs.json`; only Ember and
Stone had a shrine in the world. The other six waited on roadmap steps (S017–S040) that the
never-registered schedule was meant to build. Now they are in the field, one territory each,
from `content/regions.json`, on a ring 122 m from the Hold at seeded angles:

- **The Mere** (Tide): three pools sunk into the ground (the heightfield has basins now). A
  shell relic sits on the bottom; only an all-Tide crew wades it out.
- **The Wire Fence** (Spark): nine live posts with wires. Others are shocked (slowed, killed
  after 2 s); Spark walks through and brings the lens out.
- **The Fume Bog** (Thorn): poison gas over a cache and a Heartroot, a grub on guard. Thorns
  breathe it, and a beast that eats a Thorn takes 150 poison.
- **The Stone Stacks** (Moth): thirteen standing stones with no way in. Moths fly the feather
  out over the top; an all-Moth crew flies straight.
- **The Frost Hollow** (Frost): frozen ground and a guardian grub. Frost slaps build a freeze
  meter; full, the beast is frozen solid for 6 s.
- **The Fallen Oak** (Oak): a brass acorn of weight 40. Only Oak strength lifts it in one trip.

Why routing changed: a load now asks for a route its carriers are all immune to. The view keeps
two navmeshes (hazards walled off, hazards open) and picks by the crew. A crew with no way home
stays put and says so instead of walking through walls. Bakes run on a worker thread; carriers
wait while the routes are worked out. The field is 320 m (was 240). A minimap under the counts
shows the Hold, the safe ring, each territory as "?" until found, shrines, and stalkers at night.
Walking into a territory names it ("Found: The Mere") and the save keeps it (schema v2, golden
fixture `save-v2.json`, v1 migrates with nothing found).

Animation: sprigs ease their turns and only face the way they move when they move; settled
followers turn with the gnome; new sprigs pop up out of the sprout; thrown sprigs tumble once;
the walk cycle runs at the speed they actually move; Moths have wings that flap. The gnome's legs
swing from the hip. Beasts ease their turns and step at their real speed; carried loads bob.

**Gate.** import · check · 78 tests · seven shots read, plus one probe shot per territory.

## 2026-10-16 — Godot 4.8 beta 1 (owner ruling)

The engine moves from 4.7.2 to 4.8 beta 1 at his request. Installed side by side from the
official godot-builds release with the SHA-512 checked, not over 4.7.2. The whole gate ran on the
beta before anything changed: import, typecheck, 68 tests, five screenshots, all green, no new
warnings, renders identical. Then the defaults moved: `tools/gate.ps1` and both launchers prefer
`%USERPROFILE%\Tools\Godot-4.8*` and fall back to winget's 4.7.2; `project.godot` declares 4.8;
the 4.8 Windows export templates are installed. New: `Edit in Godot.cmd` opens the editor on 4.8.
Beta risk is accepted by the owner; if a beta breaks the gate, the fallback is one env var
(`$env:GODOT`) away and the code is unchanged.

## 2026-09-02 — S000d: the wider field and life on a clock (owner-present session)

He emptied the field in ten minutes and asked for more map and things that happen. The field
is now 240 m across (was 160) with a slow roughness noise so there are hills and downs; four
pools (water, with a fat pellet or a marble in each that only a Tide sprig will fetch; carriers
route around them); two vents; two gated pockets; 56 pellets, five relic kinds in the open,
seven grubs, 80 stones, and thickets where the noise is dense. And a clock: twelve pellet
posies each regrow a pellet on a seeded timer (150 s ± 90); field beetles roam near a home and
bolt from him and the squad (six seeds if caught; harmless); every dawn rolls two to five new
beetles and, half the time, a grub that walks in from the rim to a bed of its own. All of it
from streams named by the seed, the posy, and the day: randomness sets the problem.

Verbs added since S000c: G beside a shrine sends the squad of its type inside; the sprigs
were rebuilt cuter (big head, eyes, stick limbs, leaf/bud/bloom tops).

**Gate.** import · check · 68 tests · shots read.

## 2026-09-02 — S000c: first play feedback (owner-present session)

A and D were mirrored (camera right vector was forward x up flipped); fixed. The character is a
gnome by verdict: cap, beard, nose, tunic, boots, sword and shield. Delivery now goes to the
shrine of the carriers' type and the load is drawn up into it over 0.9 s, seeds puff from the
top and arc down to root; when the field is full the log says so. The starting cap goes from
20 to 40 because the world starts with 17 sprouts and the old cap was full after two pellets,
which read as "nothing happens." Counts on the layout use one vocabulary: in the field, of cap,
inside shrines, with you. Held Space auto-throws from 0.22 s, ramping to 0.15 s.

**Gate.** import · check · 64 tests · shots read.

## 2026-09-02 — S000b: the Pikifen pass (owner-present session)

**What changed.** Four read-only studies of Pikifen's source (MIT), re-derived at our scale and
applied where cheap: the squad's ring layout now comes from body size (1, 3, 8, 12… per ring)
with the selected type and blooms at the front; the formation anchor only moves when he moves
or the squad strays (no more idle jitter); the swarm stretches along the cursor line; the
whistle fills in 0.45 s, lands no farther than 8 m, and shortens any knockdown in its ring;
throws pick the ripest sprig within grab range and fly to a fixed apex per type (`throw_height`),
and holding Space keeps throwing at a ramping cadence; idle work is nearest-wins across enemies,
loads, and gates; attackers give up past 8 m; dismiss lays hex piles per type on an arc from
the squad's own centre with a 5 s work lock. Carrying uses the real curve (weight penalty,
0.8 ceiling, 0.3 floor), the ring turns to face the first claimant and each arrival takes the
nearest free spot, and ties in type go to the scarcer type. Seeds scatter on a golden angle
from the seed count (no roll). Sprouts mature 120 / 120 / 180 s. Enemies need both itch damage
and itch time to shake. A hit from behind an enemy does `back_multiplier`. Hazard statuses carry
a speed multiplier, a leave-cures flag, and a disables-attack flag. The knight has a 0.9 s
window after a real hit. The big pellet takes 50 carriers; relic value no longer tracks weight.

**Why.** He asked whether the Pikifen repo would have streamlined this; it would have, and it
did. Each number above replaced a guess with a value the reference engine ships and players
have tuned against for years. The two structural ideas that were too big for one pass, enemy
behaviour as data and the three-list trial model, went to the roadmap (S016, Arc 8) with their
shapes written down, so the scheduled builder gets them as work orders, not as ideas.

**Gate.** import · check · 64 tests · shots read. Notes: `docs/research/pikifen-notes.md`.

## 2026-09-02 — S000: the vertical slice and the doctrine (owner-present session)

**What exists.** A Godot 4.7 project with a pure deterministic sim (`sim/`, 57 tests green), a
view (`game/`), content tables (`content/`), a screenshot gate (`tools/gate.ps1`, `tools/shot.gd`),
and the doctrine ported from Embermarch. Playable from `Play Briarhold.cmd`.

The slice, in play: a thumb-high knight on a seeded overgrown field. An Ember shrine in the Hold's
clearing with twelve sprouts. Pluck (hold F, he walks the patch), follow in a loose ring with
per-sprig lag, select type (Q/E), throw at the cursor with an arc preview (Space), whistle with a
growing ring at the cursor (R), dismiss into piles by type (X), swarm (Shift), charge (C). Pellets
of 1/5/10 carried home on a baked navmesh at the 0.3→0.8 speed curve become seeds that arc out of
the shrine and root as sprouts; sprouts mature leaf → bud → bloom. A Stone shrine waits in the
field to be carried home (weight 12) with five Stone sprouts beside it. Three Bulb Grubs asleep
in the open with pellets at their feet: they wake, chase, telegraph on the body, bite three, and
shake off latched sprigs at an itch threshold. A fire vent with a fat pellet in it: Stone burns,
Ember does not, the whistle cures burning. A bramble gate with a pocket behind it holding an
Iron Key and a Heartroot (+10 field cap); the navmesh rebakes when it falls. Two relics in the
open. The knight's sword with a positional backstrike (×1.55, "Backstrike" on the number). Soft
day (15 min) and dangerous night (6 min): Dusk Stalkers come in from the rim for whatever is
outside the safe ring and retreat at dawn; a morning tally. Damage numbers with causes. Hold
total, field count against cap, relics and value on the layout. Title with slots, pause with the
control list, settings that exist. Saves: seed + deltas, atomic, v1, golden fixture, offline
delta on load.

**Why these choices.**
- Godot 4.7 over the Embermarch R3F stack: his call, desktop app first. GDScript over C# so the
  gate has one toolchain and the future mobile export is a setting.
- The sim stayed pure and the view stayed dumb, exactly as in Embermarch, because that is what
  makes 57 tests possible with no display and what makes the save contract enforceable.
- Held F walks him to the next sprout: standing still and mashing a key at a ring of sprouts was
  the first thing the tests said felt wrong.
- The terrain was not rendering at all for the first six shots: every ground triangle was wound
  counter-clockwise, and Godot's front faces wind clockwise, so the whole field was back-face
  culled and the grey "ground" was the procedural sky's lower hemisphere. Found by painting the
  sky ground magenta. Lesson, recorded: when a colour will not change no matter what you tune,
  check that the thing is on screen before tuning it again. The ground is now coloured in a small
  shader from world height and slope with the palette as uniforms.
- Sprig parts picked by height in the shader, not by vertex colour, because MultiMesh multiplies
  vertex colour into the instance colour and Stone sprigs came out red.
- The soft night over Pikmin's hard sunset: his profile wants to lose something, not everything,
  and hates forced stops. The safe ring makes the rule legible on the ground.

**Gate.** import · check · 57 tests · 5 shots read (desktop, throw, whistle, night, title).

**Not done, owed.** Scheduled tasks (owner's go). GitHub remote (owner's go). Weekly export. The
whistle shot showed the ring only after the harness override; a hand playtest is the real check.
