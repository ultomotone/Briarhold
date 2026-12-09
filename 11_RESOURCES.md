# RESOURCES — external material you may use

**The old "no external assets" rule is dead.** It existed when the game was a single HTML file in a
chat window. It is now a Godot project in a git repo, and that rule was the direct cause of boxy
placeholder characters. Assets may live in the repo.

**The replacement rule: licence discipline is absolute.** Every asset that enters this repo gets a
line in `CREDITS.md` recording name, author, source URL, and licence. No exceptions, including CC0.
An asset whose licence you cannot confirm does not enter the repo.

---

## Licence policy

Treat this project as if it will one day be distributed.

- **CC0** — preferred default. No attribution required. Use freely.
- **CC-BY** — acceptable. Attribution mandatory in `CREDITS.md`.
- **MIT / Apache-2.0 / ISC / BSD** — acceptable for code and libraries.
- **CC-BY-SA, CC-BY-NC, CC-BY-ND, GPL — forbidden.** Copyleft and non-commercial terms are traps.
  Study these codebases, never copy their code or ship their content.
- **"NoAI" riders** — shipping the asset in the game is fine. Never feed it to model training.

---

## Library support repo

Links and docs for physics, terrain, VFX, voxel and navigation libraries, with per-game fit, licences, effort and a "use first" pick: https://github.com/ultomotone/Game-Dev-Support (private, owner access only). Read `games/briarhold.md` there first. The library sections below were written for the three.js chassis; the support repo is the Godot-side reference.

---

## Art and animation — CC0 first

Sources, in order: **Kenney** (all CC0, glTF included), **Quaternius** (mostly CC0, verify each pack; Universal Base Characters and Animation Library 1 and 2 share one rig), Poly Pizza (CC0 filter), Poly Haven and ambientCG (textures, HDRIs), awesome-cc0 (https://github.com/madjin/awesome-cc0). Mixamo is a supplement, never a dependency. Prefer glTF/GLB, which Godot imports natively. Every asset gets a line in `CREDITS.md`.

Full source list and caveats: https://github.com/ultomotone/Game-Dev-Support/blob/main/docs/licence-and-assets.md (private repo, owner access only).

---

## Where the rest went

This file used to be the three.js and Electron text carried over from EmberMarch. Its engine sections did not apply to a Godot project and have been removed. What moved, and where to read it (private repo, owner access only):

- Data references (RS3, League of Legends, Fire Emblem): https://github.com/ultomotone/Game-Dev-Support/blob/main/docs/design-references.md. The rule stands: study the structure, never ship the names, stats or content. Pulled data goes in a gitignored `reference/` folder.
- Codebases worth reading, loot, dungeons and caves, enemy design, offline progression: https://github.com/ultomotone/Game-Dev-Support/blob/main/docs/systems-patterns.md
- Character and class readability (silhouette, squint test): https://github.com/ultomotone/Game-Dev-Support/blob/main/docs/character-clarity.md
- Libraries for physics, terrain, VFX, voxel and navigation, with Godot 4.8 fit: https://github.com/ultomotone/Game-Dev-Support
- Seam patterns for plugging an engine service into the pure sim (Briarhold's own `PathProvider` is the model): https://github.com/ultomotone/Game-Dev-Support/blob/main/docs/seam-patterns.md

Chassis replacement (engine, renderer, language, the sim/view split) is never the builder's call; see `13_ENGINE_PRINCIPLES.md`.
