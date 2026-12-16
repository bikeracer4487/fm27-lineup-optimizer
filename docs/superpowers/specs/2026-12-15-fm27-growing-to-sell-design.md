# Growing young players to sell: design

15 December 2026. A change to Player Removal (`Advisors/Removal.swift`), the Loans advice (`Advisors/LoanOut.swift`), Contracts (`Advisors/Contracts.swift`) and the planner's successor favour (`Planner/ImportanceRules.swift`), with their sentences and the screens that show them: Player Removal, Loans, Contracts and the player panel.

## Intent

The owner has reached the point in his save where he trains some youth players up only to sell them at a profit. Today the app advises selling a young player as soon as his reach is no better than cover, however much he still has to grow. His example: Brendan Clark, 16, ability 77, potential 114, Professionalism 15, on a youth contract in the U18s, is advised "sell" because he will never start for the club. That is true. But he has a lot of growth ahead, and keeping him (or loaning him out) for another year or two could sell him for much more.

Why growth should be worth money: the owner's report of 9 December (`docs/Research/fm27-loans-playing-time-development-value.md`, caiograco's FM27 code reading) gives reputation as the largest input to value, and reputation drifts towards about 45 to 55 times ability. A loan does not raise value by itself (value follows the nation table of the club holding the contract; the owner's decision of 13 December 2026 stands), but the growth a loan brings does.

## What the owner decided (15 December 2026)

1. **When to switch to selling:** a young player who will not make the team is kept to grow while his estimated growth over the next season is 5 or more, the line the app already uses for "still developing" (`LoanOutRules.developingGrowthFrom`, the owner's decision of 8 December 2026: "5 ability over a season usually moves a player's value"). Once it falls under 5, he is advised to sell as today. Chosen over a set age and over "near his ceiling".
2. **Loans:** such a player is considered by the Loans advice, by its usual rules, with a heading that says he is being grown for a sale, not to come back. This reverses, for these players only, the 13 December choice to leave every player not worth developing out of the Loans advice.
3. **Approach A, a group of its own** (below).
4. **Both levels count:** a player whose reach could be cover, no more, and one markedly lower (not expected to reach the level of the squad) are both growing to sell when they grow 5 or more a season. Growth is what earns the money, so the level does not change the case. Chosen over cover level only.
5. **Contracts recommends renewing him:** a player growing to sell is recommended for renewal on the Contracts screen, with a reason that says it keeps his sale value up (value is cut once fewer than 450 days are left). Chosen over advising a sale once the contract is short, and over leaving Player Removal's "renew first" and Contracts' "not recommended" in disagreement.

## Goals

- A player of the club's own with an outlook (23 or under) who is not worth developing here but whose growth over the next season is 5 or more is "growing to sell". His reach no longer counts against him in Player Removal while that holds.
- Player Removal advises him as it advises a player worth developing (keep to play, watch as cover, keep to develop, loan for matches), in words that say he is being grown to sell.
- The Loans advice considers him as it considers a player worth developing, with its own heading.
- When his growth over the next season falls under 5, everything is as today: his reach counts against him and he is advised to sell when his score says so.
- A player growing to sell whose contract is in the part of the Contracts list it reaches (its last 12 months, or none) is recommended for renewal there.
- Brendan Clark, on the save as of 1 July 2032, is advised to keep and develop to sell (his youth contract bars a loan until 17), not to sell, unless his other points alone reach the high level.

## Non-goals

- No transfer value or asking price is shown or estimated. FMRTE's copies in the owner's save hold no value column, so the app judges "still growing a lot", not "worth so much more".
- No extra minutes from the match planner: its development favour reads `Removal.isWorthDeveloping` and is unchanged, and its successor favour (`ImportanceRules.successors` and `successorFavour`), which today passes over players advised to leave, also passes over a player growing to sell (this design's call, from the owner's choice of A). Those minutes stay with the players developed for the team.
- The false-prospect guard, running loans' checks, Loan fit and Loan record are unchanged.
- The definition of "worth developing" (`Removal.isWorthDeveloping`) is unchanged.

## Anti-goals

- A player with real faults must not be shielded: only the reach line's points are set aside. A high wage, Temperament, Controversy, Injury Proneness or a contract running out still count, and enough of them still say sell.
- The advice must never read as if a player grown to sell is wanted back in the team.
- Player Removal and Loans must never disagree about who is growing to sell: both read the same growth figure through the same function.

## Approaches

- **A. A group of its own (chosen).** "Growing to sell" is a new test beside "worth developing". Player Removal sets the reach line's points aside for such a player and gives him the worth-developing path with its own words; Loans considers him with its own heading; the planner is untouched.
- **B. Count him as worth developing.** One test in one function, but `isWorthDeveloping` also drives the planner's favour, so fringe youngsters would take minutes from real prospects, and every sentence would read as if he is wanted back. Not chosen.
- **C. Keep "sell" and add a warning line** ("Still growing about 9 a season: selling now may leave money on the table"). Least work, but "sell" is the verdict the owner objected to. Dropped before the choice.

## The rule

**Growing to sell** (one function, read by Player Removal, Loans, Contracts and the planner's successor favour; the builder names it, e.g. `Removal.isGrowingToSell(outlook:growth:rules:)`): he has an outlook, `isWorthDeveloping(outlook)` is false, and his growth over the next season is `developingGrowthFrom` or more, compared as `LoanOut.judgement` compares it (with `LoanOut.growthNoise`, so a growth that reads "5.0" is never under 5). The growth is the one Player Removal already hands the Loans advice (`LoanOutProspect.nextSeasonGrowth`, from his outlook's estimate). No new parameter: the line is `developingGrowthFrom`, and its evidence goes on the advice where it decides.

**Player Removal**, for a player growing to sell:

- The reach line stays in his reasons with 0 points, at either level (for a markedly lower player that line carries what would otherwise be the neither-eleven, weakest and far-below-average points, all set aside together), and a clause that says why it is not counted, for example "Could become cover at striker, no more: not counted against him while he grows about 9 a season, to sell later" (the growth rounded down, as `loanJudgementLine` rounds it). The level then comes from his other points, as for anyone.
- At high or critical he is sold, released or terminated exactly as today.
- Below high, `youngAction` takes him down the worth-developing path in the same order: getting his matches → keep to play; needed where cover is thin → watch as needed for cover (with the worth-developing wording: a loan would leave the squad short); a youth contract barring a loan → keep to develop; the Loans advice not loaning him → keep to develop, staying being better; a contract of `loanForMatchesMonthsAbove` months or fewer → keep to develop, renew first; otherwise loan for matches.
- Every label and why says "to sell". Proposed: the action labels "Keep and develop to sell", "Loan out to grow for a sale" and "Keep and play" (unchanged, since playing is playing); the whys follow today's with the purpose changed, e.g. "He is growing about 9 a season and will not make your team: keep him growing to sell. He is too young to be loaned out on a youth contract." The exact words are the builder's to write in `AdvisorText` and the owner's to change.

**Loans**, for a player growing to sell: `LoanOut.placement` does not stop at `notWorthDeveloping`; he goes on through the same leagues, tiers, starts a month and stay reasons as a player worth developing. He is judged as developing (his growth is 5 or more by definition), so his established level counts. His heading reads "Loan him out to grow him for a sale: abroad allowed" (England only never applies, since that follows a reach that could pass a first choice). A player not worth developing and growing under 5 is still not considered, with today's sentence.

**Contracts**, for a player growing to sell: `Contracts.reasons` recommends renewal where it would otherwise give `.underStandard` (his worth under the first eleven's standard) or `.advisedToLeave` (he no longer is advised to leave, so that one falls away by itself). The reason is a new case with its own sentence in `AdvisorText+Contracts.swift`, for example "Still growing about 9 a season: renew to keep his sale value up, since a contract with under 450 days left cuts his value." Marked to sell by the owner still wins, as today. Its evidence is the 9 December report's contract finding (FM27 measured, caiograco's code reading) and `developingGrowthFrom`.

**The rest of the app**, for a player growing to sell, who is no longer in `RemovalReport.advisedToLeave`: the planner's successor favour passes over him (above); Training may suggest retraining him, as for any player staying; Scouting counts him as staying, which he is. The last two are this design's calls.

**Brendan Clark** (16, youth contract, U18s, 23 months left): not worth developing, growth well over 5 → growing to sell; his reach points set aside; his youth contract bars a loan until 17 → "Keep and develop to sell", unless his other points alone reach the high level. On the Loans tab he moves from "Player Removal advises moving him on" to the on-a-youth-contract group. The tests use a made-up player built like him; the owner checks the real Brendan in the installed app.

## Left to the builder

- How the purpose is carried: a flag or a purpose on `RemovalAdvice` and `LoanOutAdvice`, or new action cases. Whatever is chosen, every `switch` stays exhaustive with no `default`, and the app's filters and colours treat "develop to sell" and "loan to grow for a sale" as they treat develop and loan for matches.
- The sentences, within the rules above; each with a test.
- Where the app's presentation needs a new label or group, in `LineupAppCore` with tests; views hold layout only.
- Tests: the rule where it changes an outcome and where it does not (growth 5.0 and 4.9; cover level and markedly lower; a player worth developing is unchanged; a player growing to sell with enough other points is still sold; the planner's development and successor favours pass him over), a Brendan-like player end to end, Loans considering and not considering, and Contracts recommending and not.
- Pictures of Player Removal, Loans, Contracts and the player panel, light and dark; the scroll check if a list's rows change.
- The notes: `docs/notes/engine.md` (Advisors, Loans, and Contracts), `docs/notes/app.md`, `docs/notes/history.md`, `docs/notes/plans.md`.

## Limits

- No money: the advice says he is still growing, not what he would fetch.
- Value is scaled down once a contract has under 450 days left (about 15 months; the 9 December report), but the Contracts list shows a contract only in its last 12 months. Widening the list is not part of this change, so his value may already be a little cut when the renewal is recommended.
- More of the U18s will move from Sell to keep, since both levels count; Player Removal's list will be longer.
- Growth of 5 a season is the line for every age; the growth estimate is the outlook's, with its own limits (`docs/notes/engine.md`, the growth estimate).
- A player of 24 or over has no outlook and is never growing to sell.
