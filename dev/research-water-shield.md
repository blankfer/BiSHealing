# Water Shield, Revelation, Insight, Chain Heal on WoW: Forever (research, 15 Dec 2026)

The question: Insight (Spirit) or Revelation (crit) on the weapon, and should a resto shaman spam Chain Heal rank 1 to make Water Shield give mana?

Tags: **CONFIRMED** = a Forever source says it (Blizzard, or text read out of the Forever client by a Forever data site). **UNVERIFIED** = only a fan guide or my own reading. **CONFLICT** = Forever sources disagree.

Main sources:
- [BZ-1215] Blizzard (Kaivax), "WoW Forever Class Tuning Incoming - December 15", posted 12 Dec: https://us.forums.blizzard.com/en/wow/t/wow-forever-class-tuning-incoming-december-15/2447984
- [WFT-TAL] wowforevertalents.com Shaman talents, read from the Forever client (build 1.60.1.71427) plus hotfixes as of 15 Dec 2026: https://wowforevertalents.com/shaman/
- [WFT-AB] wowforevertalents.com Shaman abilities (spellbook): https://wowforevertalents.com/abilities/shaman/
- [WFT-PN] wowforevertalents.com patch notes (client diffs and Blizzard notes): https://wowforevertalents.com/patch-notes/
- [WH] Wowhead Forever spell pages (spell data only; tooltip text and comments did not load)
- [WIKI] warcraft.wiki.gg Forever pages

## 1. Water Shield

- On Forever, Water Shield is a **Restoration talent**: tier 3 (10 points), 1 rank. It is new to Forever. CONFIRMED [WFT-TAL]
- Current tooltip, as of 15 Dec: "surrounded by 3 globes of water. When a spell, melee, or ranged attack hits the caster or when one of the caster's spells gets a critical result, 2% of maximum mana is restored to the caster, expending one water globe. Only one globe will activate every few seconds. Lasts 10 min." CONFIRMED [WFT-TAL]
- What it adds up to: 3 globes, **2% of max mana per globe** (6% for a full shield), 10 min. A globe is **used up** by either (a) being hit or (b) **any critical spell you cast**. No passive mp5. CONFIRMED [WFT-TAL]
- Rate limit: "only one globe every few seconds". No exact number in any Forever source. UNVERIFIED (the exact seconds)
- Spell id **408510**, triggered spell 408511. Cost "None", instant, 1.5 s GCD, 10 min, "Proc Trigger Spell" + server-side script. https://www.wowhead.com/forever/spell=408510/water-shield CONFIRMED [WH]. (This is the same id as Season of Discovery's Water Shield rune, but the Forever numbers differ: SoD had passive mana, Forever has none.)
- Changes to it:
  - 8 Oct (beta): "Water Shield now accurately displays the mana restored in the buff tooltip" and "no longer says it has a 15 second cooldown (it didn't have one)". CONFIRMED (Blizzard note, quoted by [WFT-PN] and https://forevermeta.gg/class/shaman/)
  - 16 Oct (beta): "Can now trigger from any critical spell cast by the Shaman (was only critical heals)". The client text changed from "one of the caster's healing spells" to "one of the caster's spells". CONFIRMED [WFT-PN]
  - No Water Shield change in the 15 Dec tuning post, and none in the Nov/Dec hotfixes found. CONFIRMED [BZ-1215]
- **No "Improved Water Shield"** exists on Forever. The 50 Forever shaman talents (listed in full) have no talent that makes heal crits pay out with a set chance for each spell the way TBC's 33/66/100% did. On Forever, every crit already counts, but only one globe every few seconds. CONFIRMED [WFT-TAL]
- One fan guide says "every critical heal refills a globe". That is wrong: the tooltip says a crit *expends* a globe for mana. CONFLICT (https://conquestcapped.com/guides/wow-forever/wow-forever-restoration-shaman-enchants/ vs [WFT-TAL])
- Shaman Discord feedback asked for "crits should not consume charges". This is a wish only, not a change. UNVERIFIED (Icy Veins "Shaman adjustments coming early 2027", https://www.icy-veins.com/wow-forever/news/shaman-adjustments-are-coming-in-early-2027-wow-forever/ — the page blocked fetching, so this comes from the search snippet)

## 2. Revelation (Enchant Weapon - Revelation)

- Tooltip: "a chance to trigger Revelation when a non-periodic spell fails to critically strike. Revelation grants 100% increased critical strike chance to the next non-periodic spell cast. Revelation's chance to trigger is diminished as your critical strike chance increases." **Melee weapon** enchant (one-handers included). Enchanting 140, from a vendor (45 Merchant's Favor). CONFIRMED [WIKI] https://warcraft.wiki.gg/wiki/Enchant_Weapon_-_Revelation
- Enchant spell 1248805 (Effect 1: Enchant Item, Revelation (8217); Effect 2: Dummy, value 100, server-side script). https://www.wowhead.com/forever/spell=1248805 CONFIRMED [WH]
- Buff spell **1323418** "Revelation": aura "Modifies Critical Strike Chance", **value 100**, **duration 15 sec**. Its list of affected spells includes Chain Heal, Healing Wave and Lesser Healing Wave. https://www.wowhead.com/forever/spell=1323418 CONFIRMED [WH]
  - What that means: +100 is a flat bonus, so the next listed spell is in effect a **guaranteed crit**. Kami-labs says the tooltip could also mean "double your crit". UNVERIFIED (my reading of the spell data)
- Proc chance: **not published anywhere**. It is a server-side script, and the chance shrinks as your crit goes up. No internal cooldown is listed. Other stats on the enchant: none. UNVERIFIED (the number)
- Hotfixes: 10 Nov, Vampiric Embrace no longer triggers it. 25 Nov, an AoE spell rolls once per wave, not once per target. 8 Dec, Holy Shock/Light's Vigil fix. It also survives Ghost Wolf. CONFIRMED [WIKI], [WFT-PN]
  - Inference: Chain Heal is one cast (a "wave"), so it gets one roll, and that only happens if it fails to crit. UNVERIFIED

## 3. Insight (Enchant Weapon - Insight)

- A Forever **melee weapon enchant** (not a talent). Enchanting 140, from a vendor (45 Merchant's Favor), new to Forever. CONFIRMED [WIKI] https://warcraft.wiki.gg/wiki/Forever_enchanting_formulas (no wiki page of its own yet)
- Effect: "Chance to increase Spirit by 100% for 10 sec" when you cast a spell. Seen in the Blizzard Watch launch list (https://blizzardwatch.com/2026/09/21/every-new-enchant-world-warcraft-forever/) and in kami-labs (https://kami-labs.fr/en/wow-forever/enchantements-wow-forever-recuperation-revelation/). UNVERIFIED (no client or Wowhead text could be loaded)
- Beta fix, 16-18 Oct: "Mystic Mushroom and the Insight enchant: now add Spirit as they should" (it did nothing before that). CONFIRMED [WFT-PN]
- Proc chance and internal cooldown: **not published**. A Wowhead guide comment says it only procs in combat. UNVERIFIED

## 4. Chain Heal and Riptide

- Chain Heal ranks on Forever. Tooltip: "Each jump is 50% as effective as the previous target. Heals 3 total targets." On a party member it only jumps to party members. 40 yd range, 2.5 s cast. CONFIRMED [WFT-AB]
  - R1 (lvl 40): 245-282, **260 mana**
  - R2 (lvl 46): 325-373, 315 mana
  - R3 (lvl 54): 473-540, 405 mana (the top rank at 60)
- Riptide (talent, 30 points), live text as of 15 Dec: "Heals a friendly target for 445 over 15 sec, and increases the effectiveness of your Chain Heal casts directly on that target by 25%." 150 mana, 12 s cooldown. CONFIRMED [WFT-TAL]
- 15 Dec tuning: "Riptide now has an initial tick on application, and its bonus to Chain Heal is increased to 50% (was 25%)." Also "cooldown reduced to 8 seconds (was 12)" and 20% spell power per tick (was 10%). CONFIRMED [BZ-1215]. wowforevertalents marks these as **"coming 16 December"** (EU) and not yet in the client on 15 Dec. CONFIRMED [WFT-PN]
- Does Chain Heal use up Riptide? Neither the tooltip nor Blizzard says so. A fan guide says it does not. UNVERIFIED (https://www.dtgre.com/2026/11/wow-forever-riptide-not-healing-instantly.html)
- Talents that touch Chain Heal on Forever (Restoration tree, client text [WFT-TAL]):
  - **Purification** 5 ranks: healing +2-10%. 15 Dec adds "reduces the cast time of Healing Wave and Chain Heal by 0.1/0.2/0.3/0.4/0.5 seconds". CONFIRMED [BZ-1215]
  - **Tidal Focus** 5 ranks: healing spells cost 1-5% less **and +1-5% hit**. 15 Dec: "now 2/4/6/8/10% (was 1/2/3/4/5%)". CONFIRMED [BZ-1215]
  - **Tidal Mastery** 5 ranks: +1-5% crit on **healing spells only** (no longer lightning). CONFIRMED [WFT-TAL]
  - **Ancestral Healing** 3 ranks: target armor +8% (rank 1) for 15 s after a heal crit. CONFIRMED [WFT-TAL]
  - **Nature's Guidance: removed** from Forever. CONFIRMED [WFT-TAL]
  - **Improved Chain Heal: does not exist** (it was TBC). CONFIRMED [WFT-TAL]
  - New resto talents: Mindfulness (17-50% mana regen while casting), Water Shield, Riptide. Healing Way now affects only Healing Wave. Natural Grace (was Healing Grace) lowers threat. Mana Tide 88 mana/3 s, 30 yd, +25% on 15 Dec. CONFIRMED [WFT-TAL], [BZ-1215]

## 5. Guides on Insight vs Revelation and on spamming rank 1

- Wowhead resto enchant guide (Woah, updated 4 Dec): reportedly Insight for one-handers, Mighty Healing Power for two-handers. The page body would not load. UNVERIFIED https://www.wowhead.com/forever/guide/classes/shaman/restoration/enchants-consumables-pve-healer
- Conquest Capped (1 Dec): one-hander = Mighty Spirit (22 Spirit, with Mindfulness), Insight = "the cheap option". Revelation is only "an option" for Water Shield crits. UNVERIFIED https://conquestcapped.com/guides/wow-forever/wow-forever-restoration-shaman-enchants/
- Warcraft Tavern: Spirit is "the main stat you seek for mana regeneration". Crit is valuable for Water Shield. UNVERIFIED https://www.warcrafttavern.com/forever/guides/restoration-shaman/
- Rank-1 Chain Heal spam for Water Shield: **no Forever source** recommends or tests it. A Conquest Capped rotation guide says low ranks let you "fish for crits". UNVERIFIED

## Arithmetic (mine, UNVERIFIED)

- One globe = 2% of max mana. At 5,000-7,000 mana that is **100-140 mana**, less than one **rank-1 Chain Heal (260)**. Even a guaranteed crit on every cast loses mana.
- Only one globe pays every few seconds, and a 3-target Chain Heal that crits twice still pays one globe. More crits per cast do not stack.
- The shield runs dry after 3 globes and needs a recast (no mana cost, but a 1.5 s GCD).
- Revelation feeds Water Shield, but only after a non-crit. Insight's Spirit works through Mindfulness (up to 50% regen while casting).
- No source gives proc rates for either enchant, so no number-backed verdict is possible yet.

## Measured in our own raid logs (15 Dec 2026, `Logs/WoWCombatLog-*.txt`, 12 + 13 Dec raids)
- Water Shield orb = 2% of max mana: 128 at 6,405 max (12 Dec), 145 at 7,275 (13 Dec). CONFIRMED (log).
- Water Shield costs 0 mana to cast (powerCost 0 on every SPELL_CAST_SUCCESS of 408510). CONFIRMED (log).
- "Only one globe every few seconds": the shortest gap between two orbs was 3.5 s (12 Dec) and 3.8 s (13 Dec). BETA (measured, not stated).
- On bosses the shield sat EMPTY 43% (12 Dec) / 40% (13 Dec) of the time; 104 / 59 heal crits landed while it was empty.
  Orbs on bosses: 216 / 326 mana a boss minute.
- Insight (aura 1299796): 5.6-5.9% a cast, 10 s, up 18-19% of boss time (both nights).
- Revelation (1323418), measured on another raider (not Arn, who has not worn it): 11.2% a non-crit cast at 28% crit;
  74% of the buffs ended on a crit.
- Arn's casting regen in the mana window's line: 0.0 mana a second while casting.
- Insight DOUBLES Spirit, gear included: Arn's character sheet read Spirit 146, then 292 with Insight up (15 Dec 2026,
  level 60). CONFIRMED (in game). His sheet: Spirit 146 = 122 mana per 5 s not casting; 73% of regen continues while
  casting (Mindfulness 3/3 50%, Polished Driftwood Icon 8%, Green Dragon Mail 3/3 15%) -> Insight up = about +18 mana/s
  while casting, up ~19% of boss time = ~200 mana a boss minute. The log measurement above (+4 / +11 mana/s from mana
  between casts) undercounts: trust the sheet.
