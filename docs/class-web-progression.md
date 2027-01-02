# The Penobay Reach · Class Web, Attributes & Progression

*Design direction established 20 December 2026. Records creator decisions and system proposals for the expanded 18-node Class Web, granular Core Attributes, long-curve rank progression, and settlement trainer map. Nothing here is implemented yet in the playable 0.41 build ([project status](project-status.md)).*

## Where every class stands · 25 December 2026

**SPOILERS.** Green Earth for fighting, Sun for healing, Moon for scholars. All twenty: the eighteen of the web, Fighter and Healer.

![All twenty classes between Earth, Sun and Moon, as of 25 December 2026](art/classes/all-classes-2026-12-25.jpg)

- **The eight in the game** stand where the ledger shows them.
- **The eight designed** stand where their lessons would lead, moved a little so that no two touch.
- **Lancer, Blightblade, Herald and Geomancer** have no lessons yet. Their places are guesses.
- **The Moon's circle is a little wider** than the other two, because classes that lean that way stay nearer the middle.

*To be revised. A new version gets its own date and stands above this one: [how to draw it](art/classes/map/README.md).*

## The web as first painted

![The Penobay Reach Class Web reference diagram](art/concepts/maps/class-web.png)

*This picture was painted before 24 December and still has the old arrangement: healers under the Moon, scholars under the Sun. The page below is right.*

[World bible & maps](penobay-reach.md) · [Current 0.40 teachers (live prototype)](teachers.md) · [Current 0.40 economy](economy.md)

---

*Creator decision, [24 December](decisions.md#24-december--earth-sun-and-moon): fighters lean on the Earth, healers on the **Sun** and scholars on the **Moon**. Sun and Moon were the other way round until then, as in the picture above. The lock between Fighter and Healer is gone since 2 January 2027: either may learn from the other's teachers, and forgets some of their own for it. So what this page says of a lock, and of nothing trained ever being lost, no longer holds: [trainers that pull](lore.md#trainers-that-pull).*

## 1. Core Identity, Active Discipline & Switching Rules

- **Permanent Core Guild:** Choosing **Fighter** or **Healer** remains permanent through untraining ([puddleopedia.md](puddleopedia.md)). Remaining an uncommitted **Traveller** is also a valid long-term path.
- **Additive, Horizontal Web (Every Step Viable):** Because progression has no level cap and skills scale into hundreds of ranks, staying a core **Fighter**, **Healer**, or **Wayfarer** remains viable for high-end content.
- **Earned Mastery vs. Active Discipline (Protecting Hybrids like "Viper Tank"):**
  - The character screen displays your **Active Discipline** (e.g. `Fighter · Viper`, or `Fighter · Viper (Anchor)` with a Secondary Study).
  - **Training in another direction never strips your current discipline automatically.** A 400-rank Viper who trains 300 ranks of *Max Health*, *Armour Mitigation*, *Poise*, and *Challenge* with Anchor trainers keeps 100% of their Viper skills *and* full value from those general combat attributes.
  - **Explicit Switching:** Once you pass ~1,000–1,500 ranks in another discipline's prerequisites, its master offers in character to switch your Active Discipline. Accepting **sets your previous discipline's exclusive signature skills dormant** (never deleted; they can be restored later by re-attuning).
  - **Real Drawback of Spreading Thin:** **Dormant skills and training still count toward your overall experience / combat standing ("slaughter rate").** Training several advanced disciplines raises your standing without letting you use all of their signature skills at once—creating a meaningful, honest trade-off.
  - **Discipline-Gated Advanced Lessons:** Certain advanced lessons in any area are available only while your Active Discipline matches that style/attribute focus.
- **Half-Depth Secondary Study *(FFXI Subjob Feel)*:** Characters may attune **one Secondary Study** from another unlocked discipline at **half depth** (without its signature capstone).
- **Paladin ↔ Blightblade Lockout:** Both Fighter disciplines earn their magic from a **moonstone shard**, used in diametrically opposed ways (attuned vs. corrupted). A character **cannot** hold both at once—not even as a Secondary Study.

---

## 2. The 18-Node Class Web

**Earth** is the Fighter's side, **Sun** the Healer's and **Moon** the Scholar's. So a pure Healer is Pure Sun, Fighter × Healer is Earth ∩ Sun, Fighter × Scholar is Earth ∩ Moon, and Healer × Scholar is Sun ∩ Moon.

### Center Spine: Uncommitted Traveller & Hidden Scholar
- **Traveller *(Starting Base)*:** Modest combat ceiling (roughly equal to a well-spec'd **Wayfarer**; cannot heal or train advanced Fighter skills). **Allowed to train all crafting and obscure secondary skills without penalty** (bypassing the 2-craft Guild Focus limit). The **only** path to discovering **Scholar**.
- **Scholar *(Hidden & Exceedingly Rare)*:** Minimal combat impact; masters of world lore, mapping, puzzles, and non-combat utility.
  - **First Scholar skill: illumination *(creator idea, 22 December; not built)*:** A spell that gives light. It adds no combat power, but a group would want one along. Since [0.46](decisions.md#046--dark-nights-the-moon-and-a-cave) nights and caves are truly dark and everyone has a torch, but a torch takes a hand: the left puts by a Healer's moonstone, the right a Fighter's sword. *Suggestion:* the spell needs no hand, lights the whole group and reaches further, so torches stay enough to get by and a Scholar makes the difference on a deep trip. *Open:* whether it also shows things others miss (*World Perception*), and what it costs.
  - **The seventeen books *(creator decision, 2 January 2027)*:** "progressing the scholar questline will require finding reading all of these 17 books", and the player isn't told which they have read: "they need to keep that information on their own". The record [is kept](technical-architecture.md#after-0125--books-left-lying-about), nothing asks for it yet. [Where they lie](lore.md#the-seventeen-books). *Open:* the seeded trail below was meant to keep one walkthrough from spoiling everybody's path, and seventeen fixed places are the same for all. Either the books are the part that everyone shares and the seeded secrets come after, or this takes their place.
  - **World-Gated, Per-Character Seeded Trail:** No player-council gatekeeping. Each Traveller's path to Scholar is generated deterministically from their character ID (selecting 3–4 required world mysteries, puzzles, and obscure skill milestones from a larger pool of 12–15 world secrets), so no single walkthrough can spoil everyone's path while obscure trainers still give genuine warm/cold hints.

### Fighter Wing *(11 Disciplines — Matching Party Ratios)*

| Category | Class | Role & Playstyle | Unlock / Key Notes |
| --- | --- | --- | --- |
| **Pure Fighter** | **Anchor** | Line-Holder Tank — holds ground via *Max Health*, *Poise*, body-blocking, subtle `Challenge`; shields allies behind them | ~1,000–1,500 ranks in line-holding fundamentals · Fort Rostock |
| **Pure Fighter** | **Fencer** | Evasion & Counter Tank — holds attention via *Dodge*, parries, and rapid counters; excels vs. fast multi-hit packs, fragile vs. heavy sentinels | ~1,000–1,500 ranks in evasion & poise · Fort Rostock |
| **Pure Fighter** | **Strider** | Flanker & Terrain-Master — unlocks on hills/slopes/rough ground; bonus flank/rear damage, nimble scouting | ~1,000–1,500 ranks in footing, evasion & flank · Cedarhearth |
| **Pure Fighter** | **Mauler** | Heavy Physical Debuffer — hard blows that sunder armour/carapace, stagger Balance, and slow sentinel swings | ~1,000–1,500 ranks in might & fortitude · Tamarak |
| **Pure Fighter** | **Lancer** | Polearm Reach & Momentum — fights from behind tanks across bridges and Redjaw tunnels; **damage, aim, and attack speed drop if an enemy gets too close** | ~1,000–1,500 ranks in reach, poise & precision · Fort Rostock |
| **Pure Fighter** | **Ranger** | Long-Range Precision Archer — FFXI-style **distance sweet-spot**, movement slow while drawing, consumes crafted arrows | ~1,000–1,500 ranks in accuracy & bow craft · Cedarhearth |
| **Moonstone Shard *(Attuned)*** | **Paladin** | Heavy-Plate Moonstone Protector — heaviest forged plate + attuned moonstone shard (self-mend, Balance steadying, wards); diametrically opposed to **Blightblade** | Moonstone shard + heavy armour/defence · Fort Rostock |
| **Moonstone Shard *(Corrupted)*** | **Blightblade** | Low-Health Corrupted Striker — corrupted moonstone shard; **must operate at low Health** for heavy damage & vicious debuffs; diametrically opposed to **Paladin** | Corrupted moonstone shard + obscure lore · Hidden Wilds |
| **Fighter × Scholar** | **Herald** | Frontline Rhythm Support — fights beside the line, restores nearby allies' *Balance* and tempo via instruments/cadences | Unlocks via **Music / Instruments** → hidden trainer · Fort Rostock |
| **Fighter × Scholar** | **Warden** | Fauna-Reader & Tactical Support — studies island monsters, marks weak flanks for the whole party, sets light physical snares | Unlocks via **Skinning / Leatherworking** → hidden trainer · Cedarhearth |
| **Fighter × Scholar** | **Viper** | Poisons, Darts & Flank Striker — venoms, alchemical flasks, thrown darts, and close-combat flanking (only Fighter class using Alchemy) | Unlocks via **Alchemy** → hidden trainer · Tamarak |

### Healer Wing *(5 Disciplines)*

| Category | Class | Role & Playstyle | Unlock / Key Notes |
| --- | --- | --- | --- |
| **Pure Healer** | **Lifecaller** | Close-Range Deep Rescuer — **must kneel up close over the fallen** for deep raising and crisis triage (`Surge`); strictly separate from far-reach healing | ~1,000–1,500 ranks in mending & triage · Fort Rostock |
| **Pure Healer** | **Beacon** | Far-Reach & Group Mender — `Reach`, `Circle`, and sustained Spirit flow from safer ground; no deep-raising power | ~1,000–1,500 ranks in spirit, flow & reach · Moonpool Basin |
| **Pure Healer** | **Wayfarer** | Wilderness / Situational Healer — self-sufficient explorer-healer with specialized tricks, **limited combat ability**, and **limited defensive CC/peel** to escape wildlife | ~1,000–1,500 ranks in renewal, solace & survival · Tamarak |
| **Healer × Scholar** | **Conduit** | Spirit Share & Enfeebling Support — channels Spirit to other Healers (*Refresh*), eases Balance drain, lays subtle enfeebling wards | Unlocks via **Water-Fording + Alchemy** → hidden hermit |
| **Healer × Scholar** | **Geomancer** | Stone Aspect of Moonstone — places physical moonstone cairns/wards on terrain so hills, bridges, and choke points bolster allies or sap monsters | Unlocks via **Mining / Lumberjacking** → Cedarhearth Stone Ring |

---

## 3. Granular Core Attributes *(Manipulated by Trainers)*

Numbers remain hidden in ordinary play; players feel every attribute through movement, bars, animations, and qualitative teacher remarks. Trainers teach overlapping blends of these discrete attributes so theorycrafters can invent creative hybrids.

### Living Resource Pools *(Visible Bars)*
- **Health** · **Balance** · **Spirit**

### A. Physical Offense & Defense *(11 Attributes)*
| Attribute | What It Governs Physically |
| --- | --- |
| **Max Health** | Total vitality before falling |
| **Armour Mitigation** | Heavy/medium armour efficiency and physical damage reduction |
| **Fall & Toxin Resilience** | Resistance to deep fall severity, poisons, bleeds, and physical debuffs |
| **Might** | Raw melee impact, armour-cracking force, and stagger weight |
| **Accuracy** | Hit rate and bow / polearm sweet-spot consistency |
| **Flank Precision** | Bonus damage multiplier on flanks and rear strikes |
| **Dodge / Evasion** | Evading and parrying incoming blows |
| **Max Balance** | Total combat stamina pool |
| **Balance Recovery** | Rate at which Balance regenerates |
| **Poise** | Guard stability and resistance to interruption (holding the line, kneeling to raise, drawing a bow) |
| **Combat Footing** | Turn and circling agility around enemies in melee to reach flanks cleanly without losing momentum |

### B. Moonstone & Spirit *(5 Attributes)*
| Attribute | What It Governs Physically |
| --- | --- |
| **Max Spirit** | Total Spirit pool *(capped access for Paladin & Blightblade)* |
| **Spirit Recovery** | Spirit regeneration rate *(capped access for Paladin & Blightblade)* |
| **Moonstone Strength** | Healing throughput and attuned/corrupted shard potency *(capped access for Paladin & Blightblade to power their specific unlocks)* |
| **Deep Raising** | Close-range rescue depth over fallen companions *(Healer / Lifecaller only)* |
| **Channeling Efficiency** | Spirit efficiency for sustained care, *Circle*, *Beacon Reach*, *Refresh*, and placed cairns |

### C. Wilderness & Traversal *(2 Attributes)*
| Attribute | What It Governs Physically |
| --- | --- |
| **Terrain Footing** | Speed and stability on hills, slopes, and rough ground *(Pathfinding / Strider)* |
| **Water Fording** | Ability to cross shallow moving water safely *(e.g. Cattail Shallows, Tidewalking)* |

### D. Craft, Lore & Support Arts *(6 Attributes)*
| Attribute | What It Governs Physically |
| --- | --- |
| **Venom & Flask Potency** | Strength and duration of poisons and thrown alchemical flasks *(Viper / Alchemy)* |
| **Snare & Trap Craft** | Reliability of light physical snares/caltrops that slow without breaking monster AI *(Warden)* |
| **Fauna Lore** | Creature-family mastery (Redjaw, Hounds, Mossbacks, etc.) and calling weak openings *(Warden)* |
| **Musical Cadence** | Instrument mastery, song/call reach, and Balance/tempo lift *(Herald / Music System)* |
| **World Perception** | Spotting concealed ways, puzzle clues, mapping, and Scholar mysteries *(Traveller / Scholar)* |
| **Craft Mastery** | Per-guild crafting quality and yield *(Cooking, Blacksmithing, Mining/Stonecraft, Lumberjack/Woodworking, Leatherworking, Tailoring, Alchemy)* |

---

## 4. Long-Curve Progression, Lesson Books & Dungeon Pace

- **Hundreds of Ranks per Skill:** Core skills scale across **100–300+ meaningful ranks** (no hard cap), with smaller per-rank increments that make balancing easier and keep every session rewarding (~12–25 ranks/session for newcomers; ~2–5 hard-won ranks/session for veterans).
- **Measured pace *(0.48)*:** a regular three at five hours a week would reach about 850 ranks in a year and 1,000 in a year and a half. The creator [kept the range below](decisions.md#creator-decision-disciplines-open-at-1000-to-1500-ranks), aiming at about a year.
- **Emergent Discipline Unlock (~1,000–1,500 Ranks):** Players stay in their base class (**Fighter** only or **Healer** only) for roughly **1,000–1,500 total ranks**—allowing **months to a year of play** (or more for casual players) before disciplines begin opening up organically as emergent progression matching how they naturally built their character.
- **Redjaw Hive (First Group Dungeon):** Designed as a **newbie-friendly group dungeon** accessible to parties with **~100–500 total ranks** working together (North Farms sinkholes → deeper tunnels → eventually Queen's Hive under Cedarhearth for stronger groups, plus the South Farms Pathfinder back exit).
- **Variable Lesson-Book Tiers:**
  - **Tier 1 — Pebblewick Fundamentals:** **25–40 lessons/book** (thick field manuals for long early hunting sessions).
  - **Tier 2 — Frontier Outposts (Fort Rostock, Cedarhearth, Tamarak):** **12–18 lessons/book**.
  - **Tier 3 — Hidden / Eccentric Masters (Wilds):** **4–10 lessons/book** (thin, detailed folios).
- **Qualitative Teacher Remarks:** **8–10 uneven milestone bands** (e.g. ranks `1, 5, 15, 30, 55, 90, 140, 210, 300+`) so teachers reflect your growth in words for months without exposing raw numbers.
- **Crafting Focus Rule & Traveller Transition:** Fighters and Healers advance their first **2 crafting guilds** at full pace (dabbling allowed in others at reduced pace), while **uncommitted Travellers** have **no crafting penalty**. If a Traveller later commits to Fighter or Healer, they choose **2 Active Focus Crafts** while any other trained crafts go dormant (capped at dabbler output, not deleted), and the Scholar path closes. Swapping an Active Focus Craft later requires **re-indenturing at a guildhall for a steep glint/material fee with a long real-time cooldown (e.g. 2–4 weeks)** so players can pivot careers over time without craft-hopping on demand. Non-crafting obscure arts (*Music/Instruments*, *Water Fording*, *Pathfinding*) stay 100% intact and do not consume a crafting focus slot.

---

## 5. Settlement-by-Settlement Trainer Overview *(Working Names)*

- **Pebblewick *(Tier 1 Books: 25–40)*:** **Bram** *(Adventurer Tents — Traveller basics)* · **Kest & Orla** *(Fighter's Yard — Core Fighter)* · **Varn** *(yard gate — [makes Fighters](decisions.md#creator-direction-varn-is-someone-to-look-up-to))* · **Sella** *(the font — makes Healers)* · **Ena & Tovin** *(Moonstone Shrine — Core Healer)* · **Salt & Lantern** *(Cooking Guild & early Music/Instruments)*.
- **Fort Rostock *(Tier 2 Books: 12–18 — "The Front")*:** **Anchor** (*Hale*), **Fencer**, **Lancer**, **Paladin** *(Attuned Moonstone Shard)*, **Herald** *(via Music)*, **Lifecaller** (*Hesk* — close-range deep raising), and **Blacksmithing**.
- **Cedarhearth *(Tier 2 Books: 12–18 — Northern Clearcut)*:** **Strider**, **Ranger**, **Warden** (*Grell* — via Skinning/Leatherworking), **Geomancer** (*Oda* at the Stone Ring — via Mining/Lumberjacking), and **Lumberjack / Woodworking + Mining**.
- **Tamarak *(Tier 2 Books: 12–18 — Southern Marsh)*:** **Mauler** (*Brunna*, [decided](decisions.md#creator-direction-varn-is-someone-to-look-up-to); until then she teaches Fury in the hollow on the Reedsward), **Viper** *(via Alchemy)*, **Wayfarer**, **Water Fording** *(Cattail Shallows guide)*, plus **Alchemy, Leatherworking & Tailoring**.
- **Hidden Wilds *(Tier 3 Books: 4–10)*:** **Smuggler's Rest** (*Wick* — Pathfinding) · **Moonpool Basin** (*Seren* — Tidewalking & **Beacon** far-reach healing) · **Ebbrock** (*Ommet* — Unweaving) · **Hidden Moonstone Hermit** (**Conduit** — Spirit Share / Refresh) · **Hidden Wilds** (**Blightblade** — Corrupted Moonstone Shard) · **Unknown Sanctuary** (**Scholar**).
