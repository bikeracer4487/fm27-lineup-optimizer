# FM27 Loans: Playing Time, Development and Resale Value. An Evidence-Graded Report

Supplied by the owner on 9 December 2026, with FM27 at 27.2.0 (released 7 December). The owner ran the research and supplied this report, which is kept here as given apart from this paragraph and the closing section, "How this fits the save and the earlier research". It came with 45 loan reports from the owner's save, measured in `fm27-loan-playing-time-in-the-save.md`. The report's citation numbers in the text, such as \[1\], follow the "Sources" list at the end, not the "Source register" table before it: in the text \[1\] is caiograco's FM27 value thread, in the register it is a Sports Interactive feature page.

**Short answers:** (1) No evidence shows the borrowing AI manager selecting players according to the agreed loan status. The best predictor of minutes is whether your player would win the spot on ability, at a position the borrowing club's formation actually uses. (2) A loan that gives ≤5 senior starts and mostly youth football is usually no better than staying home, and often worse. Development depends mainly on monthly "match points" from minutes played at any level, and at home you keep control of individual training and can schedule friendlies. (3) Loaning a plateaued 24–35-year-old does not raise his FM27 transfer value. Value is priced from the price table of the nation whose club holds his contract. Contract length, age and a deliberate sale route matter much more than loan minutes.

## TL;DR
- **Q1:** I found no SI statement or code-level evidence that AI team selection reads the agreed loan playing time. Treat the promise as a happiness/recall flag, not a selection constraint. Score loans on depth (your player vs the borrowing club's best-12 average), formation fit, and whether the AI *opened* at Regular Starter or you negotiated it up. Wage share and fee clauses have no evidence of affecting minutes.
- **Q2:** Code-reading of the FM24 development routine (not yet verified for FM27) says growth needs roughly 125 "match points" per month. That is about 4–5 full matches a month at almost any level against opposition averaging roughly 80+ CA, and friendlies count. Facilities and coaching showed no direct effect on monthly growth. So a loan where your player mostly sits in the borrowing club's reserves loses to staying home with scheduled friendlies and your own individual-training focus.
- **Q3:** FM27 code-reading by caiograco (FM-Arena, 4 Dec 2026) used his U.C.D. League of Ireland save in season 10 (2034-35). He logged 148,944 value calculations over eight in-game days, and the final value matched the stored value for 97.8% of 107,838 players. Value is driven by reputation × the contract club's nation price table, position, age (falls after 30), contract (penalised below 450 days left), squad role/playing time (×0.3–1.2) and club status. In 492 of 492 valuations of three U.C.D. players on loan at Chelsea/PSG, value stayed on the parent club's table. There is no minimum loan status or league level that "unlocks" value. Sell directly, keep ≥600 days on the contract, and use loan-to-buy only as a delayed sale.

## Evidence labels used
[SI] official Sports Interactive material · [FM27-DATA] FM27 community testing with data · [FM27-OBS] FM27 community/press observation without data · [FM26-CARRY] FM26 or older knowledge assumed to still apply · [SPEC] inference, with reasoning given. "NO FM27 EVIDENCE FOUND" marks gaps.

**Important source caveat:** Much of the quantitative material comes from FM-Arena posters who reverse-engineer game code or run memory "harnesses" (caiograco, LightningFlik, Forsti37, GeorgeFloydOverdosed). caiograco's FM27 value work used an AI agent to read code and then checked the formulas against live game numbers.\[1\] Forsti37's and LightningFlik's development numbers come from the **FM24** routine.\[2\] Some threads titled or posted in the FM27 era contain FM24 findings. I label these accordingly.

---

## Summary of actionable findings

### Q1: Will the loanee actually get the agreed minutes?
1. **The promise does not appear to drive AI selection.** Across FM15–FM27, users report "Regular Starter"/"Important Player" loanees with zero or near-zero starts, while the AI manager says he is "playing enough".\[3\]\[4\] NO SI/code evidence was found either way. [FM26-CARRY, anecdotal; SPEC]
2. **What predicts minutes (inferred):** your player's ability × position fit relative to the borrowing club's starters; whether the borrowing formation uses his position at all; role suitability (in FM27, traits feed the AI's role-suitability rating);\[5\] and possibly reputation relative to incumbents. [FM27-DATA for traits/role suitability; FM26-CARRY/SPEC for the rest]
3. **Red flag:** the AI opened at Fringe/Squad status and only agreed Regular Starter after you pushed for 2–3 rounds. Anecdotes say the AI then plays him at the level it originally intended.\[6\]\[7\] [FM26-CARRY, anecdotal]
4. **Wage contribution, monthly fee, unused-player fee:** no evidence of any effect on selection. Treat the unused fee as compensation, not a lever. [SPEC]
5. **FM27 changes:** SI's community news post "FM27: 2D Match Engine, In-Game Editor and Deeper World Upgrades" says parent-club managers now have "slightly more leniency when considering recalling a loanee". Monthly reports cover loanees. 27.2.0 adds Tactical Effectiveness references to loan interactions (mechanics undocumented).\[8\] [SI]
6. **Monitoring rule for your tool:** compute the loanee's share of matches. Decoded FM27 thresholds: >84% of matches → level 9, >59% → level 8, >29% → level 7, >9% → level 6.\[1\] Recall at the next window if he is below roughly 30% after about 8 matches. [FM27-DATA for thresholds; SPEC for the recall rule]

### Q2: Development on loan vs at home with ≤5 senior starts
1. **Minutes at any level drive growth.** Points scale with minutes, a match-weight term (average CA of participants, competition reputation, opponent reputation) and a "level ratio".\[9\] Monthly cap is 150, about 125 is needed for near-full growth, and growth nearly stops below about 80.\[2\] [FM26-CARRY: FM24 code-reading]
2. **Youth matches are not half-value.** Median points per full match: academy U19 side about 16.5, professional sides about 15, a top first team about 20. Amateur/youth sides whose top-11 mean CA is below 80 gave 0 (median).\[2\] [FM26-CARRY: FM24 data, ~160,000 players]
3. **Facilities, coaching, morale and determination showed no clear direct effect on monthly growth** in Forsti37's 408-run harness. Professionalism and ambition do matter (×0.70 to ×1.15 and ×0.65 to ×1.48).\[2\] [FM26-CARRY: FM24 code]
4. **The hidden ceiling ("progression factor") is the real facilities risk.** It caps CA at 70/75/85/95/100% of PA and is re-rolled on certain events.\[2\]\[10\] Sources **conflict** on whether a loan triggers a re-roll.\[2\]\[10\] If it does, a low-facilities borrowing club could lower the ceiling. [FM26-CARRY, conflicting]
5. **FM27 data:** at elite academies, ages 15–17 gained about +13 to +19.5 CA/season, ages 18–19 about +6 to +10, and players aged 20+ left in youth/B teams only +1.67 to +2.00 CA/year (tiny samples).\[11\] Senior B-teams get a 4-session training pool vs 26 for youth reserves. In Troodon's tests, omitting individual focuses (Barcelona, ages 15–17, n=39) cut Pace+Acceleration growth to +8.69, vs +17.18 at Man City and +13.15 at Benfica. [FM27-DATA]
6. **Decision:** loan only if the borrowing club can credibly give ≥4–5 full matches a month (any competitive level) against opposition averaging ≥80–100 CA. Otherwise keep him and play U18/U21 games plus friendlies. [SPEC built on the above]

### Q3: Do loans improve resale of plateaued 24–35-year-olds?
1. **No measurable value gain from loaning.** Value follows the contract club's nation price table (492/492 valuations of three players on loan at Chelsea/PSG). [FM27-DATA]
2. **Reputation, the biggest value input, drifts toward 45–55 × CA**, capped by league.\[1\] For example, caiograco gives a CA 140 cap of 6,947 in Ireland (league rep 124) vs 7,680 in Serie A (181). For a player whose CA is no longer rising, a loan can at most nudge reputation, for example via trophies. [FM27-DATA; SPEC on the loan effect]
3. **Levers that move value:** contract ≥600 days left (no penalty; scaled down below 450), age (decline starts just after 30, 32 for GKs), squad role/playing time at the holding club (×0.3–1.2), club status (×0.5–2.1), and recent bids (value floor = 1.2 × highest bid in ~100 days).\[1\] [FM27-DATA]\[1\]
4. **There is no minimum loan status or league level that produces an appreciable value change**, because the mechanism isn't there. NO FM27 EVIDENCE FOUND of any loan-driven value increase. [FM27-DATA + SPEC]
5. **Better routes:** direct sale with the asking price set just under the buyer's price-check limit; lowering his squad status/expected role so smaller clubs' squad slots become acceptable to him; loan with an obligation as a delayed sale; and, for players ≤30 sold to big clubs, a sell-on clause you can later cash via the buyout.\[1\] [FM27-DATA; FM26-CARRY for loan-to-buy behaviour]

---

## Q1 in detail: loan playing time vs agreed squad status

### Does the AI manager "see" the promise?
- **NO FM27 EVIDENCE FOUND, and no code-level evidence for any version.** A targeted search of FM-Arena reverse-engineering threads, the SI bug tracker and GitHub editor projects found nothing showing that AI starting-XI selection reads the loan contract's agreed playing time. [SPEC]
- **The promise exists as a stored contract term.** FM27 Update 27.1.0 (16 Nov 2026) fixed "a freeze within the loan interaction when discussing loan playing time promise".\[12\] [SI] An FM27 editor project documents a separate loan contract holding wage share, monthly playing fee, unused monthly fee and clauses ("Can be recalled", "Can play in cup matches"). Its authors note "We don't read any of that yet."\[13\] [FM27-OBS]
- **FM26 stored or displayed the agreed status wrongly.** An SI tester (Zachary Whyte) tagged as "a known issue" the report that "agreed loans out of club default playing time to surplus to requirements regardless of initially agreed playing time".\[14\] A separate FM26 UI report says every loanee's loan report showed "surplus to requirement" even when Important Player was agreed.\[15\] [SI acknowledgement, FM26-CARRY] **Implication:** if the stored value really was "Surplus", any logic reading it would see the wrong status. It is unconfirmed whether this was display-only, and FM27 status is unknown.
- **Selection logic that is documented** uses role suitability: "Traits also feed the AI manager's rating of how well a player suits a role. That affects who it picks." (caiograco, FM27 match-engine thread).\[5\] [FM27-DATA]
- A mod developer (FMTweak, April 2025, about the vanilla FM24 AI) wrote that the AI "tends to rely too heavily on factors like player reputation, while giving too little weight to things like match fitness or the untapped potential of younger players" and "signs or loans players who then barely play".\[16\] This is a third party's claim, not SI's. [FM26-CARRY, observation]

### What the community has seen (anecdotes, flagged as such)
- FM23 bug report (2 Nov 2022, "Under Review"): "the manager isn't playing them even though they signed the player as regular starter… even when a player hasn't made a single appearance, the manager will respond by saying 'He's playing enough.'"\[17\] The reporter claimed "Only the top, top talent who can already play on UCL level can play the agreed amount."\[3\] [FM26-CARRY, anecdote]\[3\]
- SI forum (FM22 era): a player with "important player" or "regular starter" status had "two relief appearances and no starts in half a season", while the loaning manager "insists that he's met the promised playing time".\[4\] [FM26-CARRY, anecdote]
- FM-Base (date not visible): "if they offered as squad player, he will play as a squad player, even if you negotiated it to regular starter or important player."\[6\] [FM26-CARRY, anecdote]
- FM15-era SI forum: one user had loaned out "maybe 40-50 players" with first-team/key status, and failures "happened maybe two or three times" (about 5%). The opening poster said it happens "too often".\[18\] **This is the only success-rate figure found, and it is one person's recollection.** [FM26-CARRY, anecdote]
- FM24 bug report (24.2.0): AI borrowers typically open with "Fringe Player" and 0% wages, but "if you keep negotiating the fringe player playing time to regular starter, it will eventually be accepted after 2-3 rounds".\[7\]\[19\] [FM26-CARRY, anecdote] **Inference:** a status the AI concedes under pressure is not evidence it planned to start him. Log the AI's *opening* status as a separate feature. [SPEC]

### Factor-by-factor
| Factor | Evidence | Label | Practical use |
|---|---|---|---|
| Wage contribution % | None found linking it to minutes | NO FM27 EVIDENCE FOUND; SPEC | Weight 0 for minutes; it is purely financial |
| Monthly loan fee | None | NO FM27 EVIDENCE FOUND | Weight 0 |
| Unused monthly fee / unused-sub fee | Exists as a clause paid when the player is unused; a 2015 forum user doubted the AI factors it in\[18\] | FM26-CARRY; SPEC | Treat as compensation, not a lever\[20\] |
| Recall clause | Season-long loans reportedly recallable only in windows; SI says FM27 parent-club managers have "slightly more leniency when considering recalling a loanee" | FM26-CARRY (user claims); SI | Always include; your exit option |
| "Can play in cup matches" | Clause exists; no data on minutes\[13\] | FM27-OBS | Tick it: cup games add minutes (and match points) |
| Depth at his position | Community heuristic; FM27 recruitment code shows clubs plan one first-team slot per formation position at 0.96 × squad quality\[1\] | FM26-CARRY; FM27-DATA (recruitment, not selection) | Strongest proxy available\[1\] |
| CA vs borrowing squad | Same as above; squad quality Q = average score of the club's best 12 players, about 220 score points per CA point\[1\] | FM27-DATA (recruitment) + SPEC | Compare his CA × position fit with Q and with the incumbent\[1\] |
| Positional familiarity / formation | "if they are an AML when the manager never plays a formation that uses an AML then the loan is pointless" | FM26-CARRY, anecdote | Hard filter: his position must exist in the manager's preferred formation\[18\] |
| Role suitability / traits | Traits feed the AI's role-suitability rating, which affects selection\[5\] | FM27-DATA | Prefer clubs whose roles match his traits |
| Manager attributes (Working With Youngsters etc.) | Nothing found | NO FM27 EVIDENCE FOUND | Do not weight |
| Reputation vs incumbents | Mod developer's claim about vanilla AI | FM26-CARRY, observation | Small penalty if incumbents are far more reputable\[16\] |
| Fixture congestion, injuries, condition | Nothing loan-specific found | NO FM27 EVIDENCE FOUND | Mild bonus for clubs in multiple competitions (SPEC: more matches to share) |
| Club objectives/league position | FM24-era heuristic: mid-table, no-relegation affiliates give "high chance of being played"\[2\] | FM26-CARRY, heuristic | Mild bonus for safe mid-table clubs |
| Tactical Effectiveness | 27.2.0 "Integrated Tactical Effectiveness references into Reduced Playing Time and Loan interactions"\[8\] | SI (mechanics undocumented) | Read the new loan-talk text; don't model it yet\[21\] |

### How "actual playing time" is classified
caiograco decoded this mapping from match share to a playing-time level in FM27 (used in the transfer "expected role" logic): over 84% of matches → 9; over 59% → 8; over 29% → 7; over 9% → 6 (or 4); 9% or less → 5 (or 1). On the same scale, 8 = first-team regular and 9 = key player.\[1\] [FM27-DATA] **Inference:** a loanee agreed as Regular Starter who plays in more than 84% of matches would read as the higher tier. That fits your "Regular Starter agreed → Important Player actual" observation. It is unconfirmed that the loan report uses these exact thresholds, and the denominator for "matches" is undefined. [SPEC]

### When promises break
- The loanee becomes unhappy, and your loan manager may advise ending the loan. One user reported the in-game "learning centre" showing "Has little playing time" and a falling progress bar. Classification bugs also produce complaints from players who played every game.\[22\]\[23\] [FM26-CARRY, anecdote]
- AI managers recall **your** loanees for broken promises, including role/position mismatches.\[4\]\[24\] SI's community news post "FM27: 2D Match Engine, In-Game Editor and Deeper World Upgrades" says parent-club managers now have "slightly more leniency when considering recalling a loanee". [SI for FM27; FM26-CARRY for the behaviour]
- FM27 monthly reports give deeper insight into "the performances of your young players out on loan".\[25\]\[26\] [SI]
- FM27 removed the Development List. Default loan criteria (wage contribution, playing time, facilities) now sit under Club > Responsibilities > Advice & Reports > Customise Advice.\[27\] [FM27-OBS] An FM26 bug showed the loan manager rejecting goalkeeper offers because GK statuses differ from outfield ones ("First-Choice Goalkeeper" vs "Regular Starter").\[28\] [FM26-CARRY]

---

## Q2 in detail: development on loan vs at home (≤5 senior starts)

### The mechanism (FM24 code; assumed to carry over)
- **Match points per match = minutes × match weight × level ratio.**\[9\]
  - Minutes = min(minutes, 90)/5, with no 60-minute threshold. Over 45 minutes adds ±1 step for team strength and +1 for player of the match.\[9\]
  - Match weight = (average CA of participants/10 + competition level + opponent reputation/500)/40 + 0.5. Competition level = competition reputation/10; friendlies = 1, EPL = 17.\[2\]\[9\]
  - Level ratio = competition level ÷ the highest level the player has "established" himself at, clamped to 1.0–2.0.\[9\]
  - Ratings, goals and results do not count. [FM26-CARRY: LightningFlik, FM24]\[9\]
- **Cap and thresholds.** Points cap at 150. A 17-year-old needed about 3 full senior games or 6 U21 games a month to cap.\[2\] Monthly CA gain for 17-year-old Kellyman: +1.26 at 0 points, +2.72 at 125. For a 21-year-old: 0 at 0 points, +1.62 at 125. By age 26, maximum gain was about +0.84/month.\[9\] [FM26-CARRY]
- **Forsti37's larger harness** (408 runs, about 27,000 player-months, 50 seeds per cell): growth needs about 125 points per development month, "100–110 is still braked, below ~80 it nearly stops". Points per full match (median / top 10%):
  - amateur/youth sides (top-11 mean CA <80): 0 / 4–15
  - mean CA 80–100: 7 / 21
  - professional sides: about 15 / about 24
  - a top first team: 20 / 29
  - an academy U19 side: 16.5 / 22\[2\]
  
  His conclusion: "You need ~4–5 full games a month at either level. Playing at all matters far more than the level."\[2\] [FM26-CARRY: FM24]
- **Personality.** Ambition 1 gives ×0.65 growth, 18+ gives ×1.48. Professionalism 1–5 gives ×0.70, 14+ gives ×1.15. Either at 1 caps the target at 0.70 × PA. "Morale, determination, facilities, coaching and reputation showed no clear effect on growth."\[2\] [FM26-CARRY] LightningFlik's single-player tests broadly agree: 20 professionalism raised a 17-year-old's zero-minutes growth from +1.26 to +2.10 a month. Setting determination to 1 also cut growth (+0.50), so the two harnesses disagree on determination.\[9\] [FM26-CARRY]
- **Hidden ceiling (progression factor).** Every player has a tier capping CA at 0.70/0.75/0.85/0.95/1.00 × PA. Observed shares in one save were 9.5/25.7/45.2/14.7/4.9%. Tiers re-roll on a transfer (~50%), a renewal (~40%) and a first pro contract (~64%). After a move to a club with 18–20 facilities, tiers 4–5 came up 66% of the time and tiers 1–2 only 5%.\[2\] [FM26-CARRY: Forsti37] LightningFlik's 100-seed simulation: the same 166-PA youngster reached 116.4 CA after 60 months at tier 1 vs 161.2 at tier 5.\[10\] [FM26-CARRY]
  - **Conflict:** GeorgeFloydOverdosed's summary of a translated Chinese video lists "Player moves on transfer/loan (but not when player returns from loan)" as a re-roll trigger,\[10\] with training facilities/4 in the roll score.\[10\] Forsti37 says facilities "only matter through the ceiling re-roll on a transfer or contract, which a loan doesn't trigger."\[2\] **Unresolved.** If loans do re-roll, sending a youngster to a club with much worse training facilities risks a lower ceiling. [FM26-CARRY, conflicting]
- **Loan-club facilities as a direct growth term:** the "8% of 21%" figure (about 1.7% of total development) in GeorgeFloydOverdosed's FM-Arena summary was, by his own account, "pre-simulation". Forsti37's code-reading found facilities absent from the monthly routine.\[2\] Treat as negligible for direct growth. [FM26-CARRY]

### FM27-specific data
- **Troodon, FM-Arena, 27 Nov 2026:** 409 full player-seasons at Man City, Benfica and Barcelona, with maxed staff and top youth facilities.\[11\] No loan arm, so this measures the "train at home" baseline only. [FM27-DATA]
  - Man City U18s (15–17, n=17): ΔCA +18.1 to +19.5 across schedules. U21s (17–19, n=19): +8.4 to +9.8. A Tactical Understanding-heavy schedule cut CA growth by 3.5–4.3 (p≤0.001).\[11\]
  - Cross-club Branch F: ages 15–17 gained +13.2 to +17.8; ages 18–19 gained +6.3 to +7.2.\[11\]
  - Ages 20+ left in youth/B teams: +2.00 (Benfica, n=5) and +1.67 (Barcelona, n=3) CA/year.\[11\] Samples are very small.
  - Senior B-teams have a 4-session training pool vs 26 sessions for youth reserves. Benfica B (12.95) and Barça Atlètic (9.92) scored much lower "match-engine value per CA" than Man City U21 (24.75) and Benfica U23 (22.27); Troodon attributes the "~50% lower ME efficiency" to "Ball Work CA bloat".
  - Omitting individual focuses (Barcelona, ages 15–17, n=39) cut Pace+Acceleration growth to +8.69, vs +17.18 at Man City and +13.15 at Benfica. For ages 18–19 the figures were +2.87 vs +10.79 / +7.75.
  - About 63–68% of a season's CA growth came in the first half.\[11\]
- Troodon's anecdote (not data): Real Madrid's Thiago Pitarch, loaned after one season of youth training with "important player agreed playing time", "developed really well".\[11\] [FM27-OBS, anecdote]
- **FM27 training rework:** senior training tilts toward match preparation, and Individual Training remains "to improve and adapt player attributes". Tactical Effectiveness (Tactical Understanding, Player Ability, Player Buy-In, Next Match Information) replaces Tactical Familiarity.\[29\]\[30\] SI has not said that the monthly development formula changed. [SI] 27.2.0 also "Improved U21 AI team selection logic to prevent U18 players being overwhelmingly selected", which affects how many U21 minutes AI clubs give older youth loanees.\[31\] [SI]

### What this means for your ≤5-starts scenario
- **At home:** your player gets your individual-focus control (shown in FM27 to matter for attribute distribution), your facilities' ceiling roll, and you can top up minutes with friendlies. Friendlies count; with competition level 1 they earn somewhat fewer points per minute than league games, but still useful amounts. [SPEC from the FM24 formula]
- **On loan with ≤5 senior starts:** the senior starts give high per-minute points (level ratio up to 2.0 for a youngster with a low established level). But unless the borrowing club also plays him about 4–5 full youth or reserve games a month, his monthly total falls short of about 125. You also lose individual-training control and may risk a ceiling re-roll at worse facilities. [SPEC]
- **Measurable comparisons to put in your tool:**
  - Expected full-match equivalents per month at each location.
  - Mean CA of the competitions he would play in (≥80 matters, ≥100 is flat).
  - Competition reputation relative to his established level.
  - Training facilities (re-roll risk only).
  - Whether the borrowing club has a youth-pool reserve team (26 sessions) or only a senior B team (4 sessions).
  
  Coach star ratings and league reputation have no direct growth effect in the code-reading evidence. [FM26-CARRY/SPEC]
- **Verdict:** a loan where the player mostly sits in the borrowing club's reserves is worse than staying home, unless those reserves play him 4–5 full games a month. Loans start paying off when they deliver senior minutes in volume, which is the opposite of your scenario. [SPEC]

---

## Q3 in detail: resale value of plateaued 24–35-year-olds

### How FM27 values a player (caiograco, FM-Arena, 4 Dec 2026, FM27 pre-27.2.0)
Every player is revalued about once a week. Using his U.C.D. League of Ireland save in season 10 (2034-35), caiograco logged 148,944 value calculations over eight in-game days, and the final value matched the stored value for 97.8% of 107,838 players. [FM27-DATA]
1. **League price:** current reputation (0–10,000) is looked up in a 20-step price table. The table belongs to the **nation of the club holding his contract**. England: rep 5,000 = £800k, 6,000 = £8m, 6,500 = £20m, 7,000 = £35m. Ireland at 6,500 = £859k.\[1\]
2. **Position:** ×1.0 attackers, ×0.95 midfielders, ×0.9 defenders, ×0.75 GKs.\[1\]
3. **Age:** value starts falling just after 30 (32 for GKs), and the cut reaches 90% after five years.\[1\]
4. **Contract:** "Nothing changes with 600+ days left. Below 450 days the value is scaled down by the days left."\[1\]
5. **Squad role and playing time:** star ×1.2, important ×1.1, regular ×1.0, squad ×0.9, backup 0.55. A playing-time adjustment runs from +0.1 to −0.35, so a non-playing B-team player gets ×0.3.\[1\]
6. **Potential:** under-25s only.\[1\]
7. **Club status/owner:** ×0.5–2.1.\[1\]
8. **Final rules:** values under about 1,000 become 0 (about 40% of all players in caiograco's season-10 save), and values are capped at 300m. The value floor is 1.2 × the highest bid in about the last 100 days and 1.1 × any active offer.

Wage is not one of the listed value steps. [FM27-DATA]

### Do loans help?
- caiograco: "Do loans help? No… I tested it with three U.C.D. players on loan at Chelsea and PSG: 492 of 492 valuations still used Ireland's table, because the value follows the contract club." [FM27-DATA]
- **Reputation** "is pulled toward 45-55 × his CA, a quarter of the way each update", capped by league. Example caps: CA 120 → 6,421 in Ireland (league rep 124) vs 6,720 in Serie A (181); CA 140 → 6,947 vs 7,680; CA 160 → 7,473 vs 8,640. Trophies and events add, with smaller gains at higher reputations. [FM27-DATA] For a plateaued player, reputation converges to a CA-determined target. A higher-reputation loan league could only raise the cap by about 5–16% (more for higher-CA players), and it is unknown whether the cap uses the loan club's league. [SPEC]
- **Unknown:** whether the squad-role/playing-time multiplier for a loanee is computed from loan-club or parent-club appearances. If it uses parent-club data, a loan could even *depress* value. Open question. [SPEC]
- **Willingness to move:** a player's expected role is "the higher of his contract squad status and his playing-time level". To accept a squad role (level 6) at a buyer he needs "Fringe or lower and under 60%" of matches.\[1\] A loan where he plays more than 60% raises his expectations and can make him refuse realistic buyers' squad roles. [FM27-DATA + SPEC]
- **Who shortlists him:** an AI club shortlists a player only if his position rating is ≥18/20, he has been at his club ≥400 days, he is affordable, and his score falls between 0.8× and 1.2× the slot requirement. Level 7 "squad player" slots have a median age of 28.\[1\] SI's own Featured Content page says that in FM27 "the target shortlists of AI managers and Directors of Football have been re-evaluated to better account for how they prioritise experience and leadership in the dressing room." [FM27-DATA; SI]

### Minimum status or league for an appreciable improvement?
No loan status or league threshold changes his value, because value is priced on your club's nation table. NO FM27 EVIDENCE FOUND of loan-driven value gains, and no community test was found measuring AI transfer interest before and after a loan. [FM27-DATA + SPEC]

### What to do instead
- **Keep ≥600 days on the contract** while selling. Avoid letting it fall under 450 days.\[1\] [FM27-DATA]\[1\]
- **Sell before 31** where possible. [FM27-DATA]\[1\]
- **Price under the buyer's limit.** For targets below first-team level, the AI's price limit is roughly his base value × (1 + score/requirement − 1). The intermediary tries your asking price ×1, ×0.75, ×0.75², and so on, so "one rung too high costs you 25%". The intermediary's "Expected Offer Value" is not reliable.\[1\] [FM27-DATA]
- **Lower his expected role** (e.g. Surplus to Requirements, low match share) so buyers' squad slots become acceptable to him. In caiograco's one live example this turned a negative interest score positive.\[1\] [FM27-DATA, n=1]
- **Loan with obligation as a delayed sale.** FM24-era anecdote: AI clubs often walked away when an option to buy was added, and AI loan-to-buy proposals "almost always include very high (30-40%) next sale".\[32\] FM27 27.2.0 fixed Future Additional Fees disappearing from accepted loan-to-buy offers and now shows them in Loan Offer messages.\[33\]\[34\] [FM26-CARRY anecdote; SI]
- **Sell-on buyout** (players ≤30 sold to big clubs): the buyout = sell-on % × value at the new club × 0.65–0.8. It requires ≥90 days at the buyer, ≥365 days left on his contract, no state-backed buyer, and buyer budget ≥5× the buyout. Two £1.2m players sold to Chelsea had 40% clauses worth $15.75m–$16.5m after 90 days.\[1\] [FM27-DATA]

---

## Source register

| # | Source | Date / version | Label | URL |
|---|---|---|---|---|
| 1 | SI: FM27 2D Match Engine, In-Game Editor and Deeper World Upgrades (recall leniency, monthly loan reports) | Pre-release 2026 / FM27 | SI | https://www.footballmanager.com/fm27/features/fm27-2d-match-engine-game-editor-and-deeper-world-upgrades |
| 2 | SI: FM27 Training and Tactical Effectiveness | ~9 Oct 2026 / FM27 | SI | https://www.footballmanager.com/fm27/features/fm27-training-and-tactical-effectiveness |
| 3 | SI: FM27 Update 27.1.0 changelist | 16 Nov 2026 / 27.1.0 | SI | https://community.sports-interactive.com/forums/topic/613284-fm27-update-2710-changelist/ |
| 4 | SI: FM27 Update 27.2.0 changelist (Steam) | 7 Dec 2026 / 27.2.0 | SI | https://store.steampowered.com/news/app/4530370/view/681894639300511878 |
| 5 | fmscout: FM27 Transfers, What's New | 21 Oct 2026 / pre-release | SI (secondary) | https://www.fmscout.com/a-fm27-transfers.html |
| 6 | caiograco: FM 27 Beyond the match engine (values, reputation, recruiting) | 4 Dec 2026 / FM27 (pre-27.2.0) | FM27-DATA | https://fm-arena.com/threads/fm-27-beyond-the-match-engine-player-values-transfers-reputation-and-recruiting.742/ |
| 7 | Troodon: FM27 Youth Development Research | 27 Nov 2026 / FM27 | FM27-DATA | https://fm-arena.com/threads/fm27-youth-development-research-optimal-u18-u21-training-schedules-progression-guide.549/ |
| 8 | GeorgeFloydOverdosed + Forsti37: Summary of recent findings (FM24 code harness) | 15–16 Nov 2026 / FM24 | FM26-CARRY | https://fm-arena.com/threads/summary-of-recent-findings-for-optimal-play-in-fm24.152/ |
| 9 | Hidden, variable, probabilistic cap to CA growth | 13 Nov 2026 / FM24 (tool also built for FM26/27) | FM26-CARRY | https://fm-arena.com/threads/the-hidden-variable-probabilistic-cap-to-ca-growth.115/ |
| 10 | LightningFlik: training and development conventional wisdom (Match Points) | Undated / FM24 | FM26-CARRY | https://fm-arena.com/thread/20900-some-training-and-development-conventional-wisdom-for-fm24/ |
| 11 | Zippo: Player Development and Training tests | FM22/23 era | FM26-CARRY | https://fm-arena.com/thread/2671-player-development-and-training/ |
| 12 | SI bug: Agreed Loan out playing requirements ("known issue") | FM26 | FM26-CARRY (SI ack.) | https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/1883_transfer-scouting-contracts-intermediaries/agreed-loan-out-playing-requirements-r24171/ |
| 13 | SI bug: Loan report issues (agreed status shown as Surplus) | FM26 beta | FM26-CARRY | https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/user-interface/2166_advanced-access-betas-ui-issues/2074_general-user-interface-issues/loan-report-issues-r30833/ |
| 14 | SI bug: Development Loan settings reject GK offers | 11 Nov 2025 / FM26 | FM26-CARRY | https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/1883_transfer-scouting-contracts-intermediaries/development-loan-playing-time-settings-result-in-gk-loan-offers-being-rejected-r39967/ |
| 15 | SI bug: Extremely High Number of Loan Players Not Played Enough | 2 Nov 2022 / FM23 | FM26-CARRY, anecdote | https://community.sports-interactive.com/bugtracker/previous-versions/football-manager-2023-bugs-tracker/759_all-other-issues/extremely-high-number-of-loan-players-not-played-enough-r11080/ |
| 16 | SI bug: Every loan offer comes back Fringe Player | 24.2.0 / FM24 | FM26-CARRY, anecdote | https://community.sports-interactive.com/bugtracker/previous-versions/football-manager-2024-early-access-bugs-tracker/transfers-scouting-contracts-and-agentsintermediaries/every-loan-offer-for-my-players-come-back-with-fringe-player-playing-time-r20822/ |
| 17 | SI forum: Realism of Loan Unhappiness & Recalls | ~2022 / FM22–23 | FM26-CARRY, anecdote | https://community.sports-interactive.com/forums/topic/560323-realism-of-loan-unhappiness-recalls/ |
| 18 | SI forum: Making sure loan players actually get playing time | ~2015 / FM15 | FM26-CARRY, anecdote | https://community.sports-interactive.com/forums/topic/353014-making-sure-loan-players-actually-get-playing-time/ |
| 19 | SI forum: Loaning out players, playing time | ~2022 | FM26-CARRY, anecdote | https://community.sports-interactive.com/forums/topic/555024-loaning-out-players-playing-time/ |
| 20 | FM-Base: Loaning out players, playing time | Undated | FM26-CARRY, anecdote | https://fm-base.co.uk/threads/loaning-out-players-playing-time.171963/ |
| 21 | FMTweak dev blog (mod developer on vanilla AI selection) | Apr 2025 / FM24 | FM26-CARRY, observation | https://fmtweak.com/fmtweak-dev-blog-april-2025/ |
| 22 | FMLibreEditor issue #81 (FM27 loan contract fields) | 2026 / FM27 Steam build 26340721 | FM27-OBS | https://github.com/tozmoz/FMLibreEditor/issues/81 |
| 23 | sortitoutsi: Build A Nation in FM27 (Development List removed; Customise Advice defaults) | 2026 / FM27 | FM27-OBS | https://sortitoutsi.net/content/81057/how-to-build-a-nation-in-fm27-complete-setup-guide-10-best-starter-clubs |
| 24 | SI forum: Official FM27 Feedback Thread (loan-related complaints) | Nov 2026 / FM27 | FM27-OBS, anecdote | https://community.sports-interactive.com/forums/topic/612416-the-official-fm27-feedback-thread/page/52/ |
| 25 | SI forum: Can anyone tell me if this has been fixed in 26? (loan-to-buy behaviour) | 2025 / FM24–26 | FM26-CARRY, anecdote | https://community.sports-interactive.com/forums/topic/602553-can-anyone-tell-me-if-this-has-been-fixed-in-26 |
| 26 | sortitoutsi: Recalling & Terminating Loan Deals (recall-window claims) | Old thread / user claims | FM26-CARRY, anecdote | https://sortitoutsi.net/content/24866/recalling-terminating-loan-deals |

---

## Open questions (testable in your save)
1. **Does AI selection read the loan promise at all?** Test: loan two near-identical players to similar clubs, one at Regular Starter (AI-opened) and one negotiated up from Fringe, and compare match share over 10+ matches. Repeat across 10+ loans.
2. **Does a loan re-roll the hidden progression ceiling?** Sources conflict. If you use FMRTE/Live Editor, read the tier before and after a loan.
3. **Which appearances feed a loanee's playing-time value multiplier:** the loan club's or yours? Test by watching a fringe 26-year-old's value week to week before and during a loan where he starts.
4. **Does the loan report's "Actual Playing Time" use caiograco's 84/59/29/9% thresholds?** Check by computing match share against the report.
5. **Did 27.1.0/27.2.0 "AI transfer behaviour" tweaks change the value or shortlist formulas?** caiograco's data predates 27.2.0 (7 Dec 2026).
6. **What does the new Tactical Effectiveness text in loan talks actually change?** SI has documented it only as "references".
7. **Do the FM24 match-point formula and the ~125/month threshold hold in FM27?** No FM27 replication was found.

---

## Practical checklist / scoring heuristic for a loan-recommendation tool

**Support grades:** A = FM27 code-reading or data; B = FM24/FM26 code-reading or data assumed to carry over; C = repeated anecdote or heuristic; D = speculation. Weights are my suggestions, not measured.

### Module 1: Minutes-delivery score (Q1)
| Input | How to measure | Suggested weight | Support |
|---|---|---|---|
| Formation fit | Borrowing manager's preferred formation contains his natural position (hard gate) | Gate | C |
| Depth rank | His CA × position fit vs the incumbent at that slot, and vs 0.96 × Q (Q = average of the club's best 12) | 35% | A (recruitment code) / D (as selection proxy) |
| AI opening status | Did the AI open at ≥ Regular Starter? (−25 points if you negotiated it up 2+ tiers) | 20% | C |
| Role/trait suitability | His traits match the borrowing manager's roles | 15% | A (traits feed AI role rating) |
| Reputation vs incumbents | Penalty if incumbents' reputation is much higher | 10% | C |
| Competitions | Club in cups/continental play, with "Can play in cup matches" ticked | 10% | D |
| Club stability | Mid-table, low relegation risk | 10% | C |
| Wage %, loan fee, unused fee | Ignore for minutes | 0% | D (no evidence) |
| Recall clause | Required; season-long recalls in windows only | Gate | SI / C |
| In-season monitor | Match share <30% after ~8 matches → flag a recall | n/a | A (thresholds) / D (rule) |

### Module 2: Development score (Q2), comparing home vs loan
| Input | How to measure | Support |
|---|---|---|
| Full-match equivalents per month (all levels, including friendlies at home) | Target ≥4–5; below ~80 points/month growth nearly stops | B |
| Competition strength | Mean CA of sides he plays in (≥80; ≥100 flat) | B |
| Level ratio | Competition reputation/10 ÷ his established level (higher = up to 2× points per minute) | B |
| Age | ≥20 and stuck in youth/B teams ≈ +2 CA/year (tiny n) | A |
| Individual-training control | Home = yes; loan = no (with focuses, Pace+Acc grew +17.18 at Man City and +13.15 at Benfica, vs +8.69 at Barcelona without, ages 15–17) | A |
| Reserve type at borrowing club | Youth-pool reserves (26 sessions) > senior B team (4 sessions) | A |
| Training facilities gap | Only via a possible ceiling re-roll; penalise loans to much worse facilities | B (conflicting) |
| Professionalism/ambition | Multipliers apply at both locations; use to rank priority, not location | B |
| Coach stars, league reputation | No direct growth effect found; weight about 0 | B |

**Decision rule:** prefer the loan only if its projected monthly match points ≥125 **and** exceed home's projected points (with friendlies) by a clear margin. Otherwise keep the player.

### Module 3: Sell-readiness score (Q3)
| Input | Rule | Support |
|---|---|---|
| Contract days left | ≥600 = no penalty; <450 = scaled down; renew before selling | A |
| Age | Value decline starts just after 30 (32 GK) | A |
| Reputation vs 45–55 × CA | If reputation is already near 55 × CA, no upside from waiting | A |
| Squad role/playing time at your club | ×0.3–1.2; avoid "backup + no minutes" if you want a high listed value | A |
| Expected role vs buyer slots | For squad-slot buyers: Fringe or lower and <60% match share | A |
| Loan as a value booster | Weight 0; value follows the contract club's nation table | A |
| Sale route | Direct sale priced under the limit > loan-with-obligation > plain loan | A / C |
| Sell-on (≤30, big-club buyer) | Ask up to 50% in steps of 10 | A |

## Sources

1. [FM 27 - Beyond the match engine: player values, transfers, reputation and recruiting](https://fm-arena.com/threads/fm-27-beyond-the-match-engine-player-values-transfers-reputation-and-recruiting.742/)
2. [Summary of recent findings for optimal play in FM24](https://fm-arena.com/threads/summary-of-recent-findings-for-optimal-play-in-fm24.152/)
3. [Extremely High Number of Loan Players Not Played Enough - All Other Issues - Sports Interactive Community](https://community.sports-interactive.com/bugtracker/previous-versions/football-manager-2023-bugs-tracker/759_all-other-issues/extremely-high-number-of-loan-players-not-played-enough-r11080/)
4. [Realism of Loan Unhappiness & Recalls - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/560323-realism-of-loan-unhappiness-recalls/)
5. [Player traits in FM: do they matter?](https://fm-arena.com/threads/player-traits-in-fm-do-they-matter.198/)
6. [Loaning out players- playing time](https://fm-base.co.uk/threads/loaning-out-players-playing-time.171963/)
7. [Every Loan offer for my players come back with "Fringe Player" playing time - Transfers, Scouting, Contracts and Intermediaries - Sports Interactive Community](https://community.sports-interactive.com/bugtracker/previous-versions/football-manager-2024-early-access-bugs-tracker/transfers-scouting-contracts-and-agentsintermediaries/every-loan-offer-for-my-players-come-back-with-fringe-player-playing-time-r20822/)
8. [Football Manager 27 Patch Notes & Latest Update](https://joinkult.gg/games/football-manager-27/patches)
9. [Some training and development conventional wisdom for FM24](https://fm-arena.com/thread/20900-some-training-and-development-conventional-wisdom-for-fm24/)
10. [The hidden, variable, probabilistic cap to CA growth](https://fm-arena.com/threads/the-hidden-variable-probabilistic-cap-to-ca-growth.115/)
11. [FM27 Youth Development Research: Optimal U18–U21 Training Schedules & Progression Guide](https://fm-arena.com/threads/fm27-youth-development-research-optimal-u18-u21-training-schedules-progression-guide.549/)
12. [FM27 Update 27.1.0 Changelist - FM27 Updates - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/613284-fm27-update-2710-changelist/)
13. [Findings from FM27: clause kinds, sale value, not for sale, contract type · Issue #81 · tozmoz/FMLibreEditor · GitHub](https://github.com/tozmoz/FMLibreEditor/issues/81)
14. [Agreed Loan out playing requirements - Transfer, Scouting, Contracts & Intermediaries](https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/1883_transfer-scouting-contracts-intermediaries/agreed-loan-out-playing-requirements-r24171/)
15. [Loan report issues - General UI Issues](https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/user-interface/2166_advanced-access-betas-ui-issues/2074_general-user-interface-issues/loan-report-issues-r30833/)
16. [FMTweak Dev Blog April 2025 - FMTweak](https://fmtweak.com/fmtweak-dev-blog-april-2025/)
17. [Extremely High Number of Loan Players Not Played Enough - All Other Issues - Sports Interactive Community](https://community.sigames.com/bugtracker/football-manager-2023-bugs-tracker/759_all-other-issues/extremely-high-number-of-loan-players-not-played-enough-r11080/)
18. [Making sure loan players actually get playing time - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/353014-making-sure-loan-players-actually-get-playing-time/)
19. [Every Loan offer for my players come back with "Fringe Player" playing time - Transfers, Scouting, Contracts and Intermediaries - Sports Interactive Community](https://community.sports-interactive.com/bugtracker/football-manager-2024-early-access-bugs-tracker/transfers-scouting-contracts-and-agentsintermediaries/every-loan-offer-for-my-players-come-back-with-fringe-player-playing-time-r20822/)
20. [Explain loan negoations to me - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/403082-explain-loan-negoations-to-me/)
21. [Football Manager 27 - FM27 Update 27.2.0 Changelist - Steam News](https://store.steampowered.com/news/app/4530370/view/681894639300511878)
22. [Loaned player complains about playtime despite playing every game possible - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/593377-loaned-player-complains-about-playtime-despite-playing-every-game-possible/)
23. [Players unhappy with agreed playing time. - Player & Staff Interactions, Happiness, Appointments & Team Meetings - Sports Interactive Community](https://community.sports-interactive.com/bugtracker/previous-versions/1644_football-manager-26-bugs-tracker/1884_player-staff-interactions-happiness-appointments-team-meetings/players-unhappy-with-agreed-playing-time-r37118/)
24. [Recalling loan players - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/560330-recalling-loan-players/)
25. [FM27: 2D Match Engine, In-Game Editor and Deeper World Upgrades - News - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/612208-fm27-2d-match-engine-in-game-editor-and-deeper-world-upgrades/)
26. [FM27 Transfers: What's New and How It Works](https://www.fmscout.com/a-fm27-transfers.html)
27. [How to "Build A Nation" in FM27: Complete Setup Guide & 10 Best Starter Clubs - General Discussion - FM27 - Football Manager 27](https://sortitoutsi.net/content/81057/how-to-build-a-nation-in-fm27-complete-setup-guide-10-best-starter-clubs)
28. [Development Loan Playing Time settings result in GK loan offers being rejected - Transfer, Scouting, Contracts & Intermediaries - Sports Interactive Community](https://community.sports-interactive.com/bugtracker/1644_football-manager-26-bugs-tracker/1883_transfer-scouting-contracts-intermediaries/development-loan-playing-time-settings-result-in-gk-loan-offers-being-rejected-r39967/)
29. [FM27: Training and Tactical Effectiveness](https://www.footballmanager.com/fm27/features/fm27-training-and-tactical-effectiveness)
30. [FM27 Tactical Effectiveness explained, plus the new training - FMPortugal](https://fmportugal.net/en/fm27-treinos-eficacia-tatica/)
31. [FM27 Update 27.2.0 ( preview )](https://fm-arena.com/threads/fm27-update-27-2-0-preview.831/)
32. [Can anyone tell me if this has been fixed in 26? - Football Manager General Discussion - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/602553-can-anyone-tell-me-if-this-has-been-fixed-in-26)
33. [FM27 Update 27.2.0 - Official Patch Notes - FM27 Updates - Sports Interactive Community](https://community.sports-interactive.com/forums/topic/613834-fm27-update-2720-official-patch-notes/)
34. [Football Manager 2027 Patch 27.2.0 - Hotfix Update for FM27](https://www.fmscout.com/a-fm27-update-27.2.0.html)

## How this fits the save and the earlier research (added by this project, 9 December 2026)

- **The owner's save answers open question 4 and part of Q1.** The loan report's "Actual Playing Time" matched the agreed status on all 45 of the owner's 2030/31 loans. That includes a loan at 1.5 starts a month still shown as "Important Player", and a "Fringe Player" who started 43 of 45 games. The screen repeats the agreement; it does not apply the 84/59/29/9% thresholds above. Important Player loans gave a median of 4.0 starts a month against 4.1 for Regular Starter, and 4 of 34 starting-status loans fell under 3 a month (`fm27-loan-playing-time-in-the-save.md`).
- **Two single cases in the save fit the report's factors, and one of them also fits status mattering.** At Crawley two of the owner's forwards, both Important Player, split 30 starts and 14: depth at his position, as Q1 ranks first. At Belper two of the owner's wingers of the same ability (66), loaned the same week, split 29 starts of 29 games for the Regular Starter and 3 for the Fringe Player. That is the opposite of "the promise does not drive selection", in one case.
- **Where it differs from `fm27-league-level-minutes-and-development.md` (L1):**
  - Q2 gives the Premier League's competition level as 17. L1 quotes LightningFlik's later post: "The Premier League is 18 and Serie A is 17".
  - Q2 says friendlies "count" at "somewhat fewer points per minute than league games". Under the same FM24 formula (L1, Q1) a friendly is non-competitive: the match weight loses its floor of 1.0 and the level ratio's floor drops to 0.85. L1 has a U21 friendly at 29 points against about 36 to 59 for a full senior league match to a youth-established player.
  - Q2's "about 4–5 full matches a month" is Forsti37's median for players of every age. L1's 3 to 4 senior starts are for a player established only in youth football, at the full level ratio of 2.0.
- **Q3 overlaps earlier documents.** caiograco's value thread is L1's E9. Whether playing a player raises his fee is `fm27-selling-and-loans.md`; whether it raises AI interest, `fm27-playing-time-and-transfer-interest.md`. Q3's FM27 code-reading (value priced on the contract club's nation table, 492 of 492 valuations on loan) is newer and firmer than either.
- **Not checked here:** the report's sources were not re-read. Its FM24 and FM26 findings are labelled carried over, as the project's rule allows.
