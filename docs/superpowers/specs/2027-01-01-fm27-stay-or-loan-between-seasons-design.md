# Stay or loan between seasons: short design

1 January 2027. The owner's choice ("all three"), after asking about Joe Tivey.

## Why

The app advised loaning Joe Tivey out in mid-July 2035. He is 20, ability 161 of 187, second choice at right centre midfield, and started 35 of the club's 67 competitive matches last season, growing 18 points. The advice came from one test: he had started 1 of the last 6 competitive matches, which in July are last May's. By the growth estimate of the same day (`docs/Research/fm27-growth-at-home-and-on-loan-in-the-save.md`, section 6) staying is worth about +11.5 to him against +8.5 as a regular starter on loan in the Premier League.

Two faults stand behind it:

- Between seasons the matches test reads the tail of the old season.
- The Loans tab never weighs growth, and Loan candidates, which does, counts no home starts for anyone in July.

## Goals

1. A player who got his matches over last season is not called short of matches in the close season.
2. In July a bid is set against staying at the starts he had here last season.
3. The Loans tab keeps a player when staying is expected to grow him more than the league it would aim him at.

## Not goals

- No change to the growth estimate's numbers, to the bar of 3 starts a month, or to the aim and fallback leagues.
- No change to who is first choice, needed for cover or in the squad plan: those reasons to stay come first, as now.

## What would make it a failure

- A young player who truly is not playing being kept because of matches from long ago. Last season is read only while this season has too few matches to judge by.

## Approaches

- **Chosen: three small rules, each where its fault is.** The matches test, the staying estimate and the Loans advice each gain one rule.
- **The matches test alone.** It would put Tivey right and leave the next player, who starts one match in four and would still grow more here, advised to go.
- **One rule on the Loans tab (growth only), dropping the matches test.** Turned down: "getting his matches here" also decides who is kept to play on Player Removal, and the owner's rule of a third of the matches is his.

## The three changes

### 1. The matches test between seasons

`Development.matchesHere` counts a player's starts over the competitive matches of the last 60 days, or the last six when the 60 days hold fewer.

- **New:** in June and July, or whenever the 60 days hold fewer than six, his starts are counted over every competitive match from 1 August of the season the matches counted back belong to, up to today. In July 2035 that is all of 2034/35 and anything played since.
- Matches he could not play in are left out, as now, and so are friendlies.
- If that still gives fewer than six, his place in the elevens decides, as now.
- The line reads: "He has started 35 of your 67 matches since 1 Aug 2034, not counting friendlies."
- The share asked stays a third.

### 2. Staying, in July

`LoanCandidates.staying` reads his starts for the club this season from FMRTE. In July those are reset to nothing and the new season has not begun, so it counts none.

- **New:** before 1 August of the coming season, his starts a month are his starts in the club's confirmed competitive matches of the season just ended, over the months he was here in it (1 August or the day he joined, to 31 May; a month at the least).
- A player who was out on loan last season has none, which is right: he did not start here.
- The line says which it is: "at 3.4 starts a month for you last season".

### 3. The Loans tab weighs growth

`LoanOut.placement` advises a loan when a league passes the bar of starts.

- **New:** before it does, it sets staying against the loan by the growth estimate. Staying is counted from the later of today and 1 August to 31 May, at his starts here (as change 2 reads them); the loan from the same day to 30 April, as a regular starter in the league it would aim him at, and in the fallback league.
- When staying comes to as much as the better of the two or more, he is under Better staying, with: "Staying is likely to grow him more: about +9.2 at 2.0 starts a month here, against about +8.5 as a regular starter in the Premier League (this tool's estimate, from your own loans)."
- The reasons to stay that exist come first: in the U18s at 17 or under, and in the squad plan's first eleven.
- A league given as a reputation band, which has no starts figure, is taken at the bar of 3.
- Player Removal follows as it does for any player better staying: "Keep and develop".

## For Joe Tivey

- Player Removal: "Keep and play". He has started 35 of 67 since 1 August 2034.
- The Loans tab lists him under "Getting his matches here".

## What stays the builder's to settle

- How the match history reaches the Loans advice and Loan candidates.
- The names of the new fields, and where the day loans are measured to (30 April) is kept.
- The sample data and the pictures that show the two new lines.

## What is checked at the end

- Both suites pass with no warnings; the pictures of the Loans tab and Player Removal are looked at.
- On a copy of the owner's data: Tivey's advice, and every player who moves between "Loan him out", "Better staying" and "Getting his matches here", by name.
