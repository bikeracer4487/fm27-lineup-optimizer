# Bans by competition: design

23 December 2026. Agreed with the owner in conversation the same day: the cups split, a match count beside each
competition, and the other calls as put to him. What was settled after that is marked "this design's call".

## Why

FMRTE shows that a player is banned, not in which competition or for how long. The owner's players can be suspended
separately in the Premier League, the FA Cup, the Carabao Cup and the Champions League, so the app left them out of
matches they could play, for months after a red card. He pressed "Their bans are not for this match" on nearly every
fixture and then left out the suspended players by hand. He wants to say once where each player is banned, and have
this fixture and the later ones come out right.

## Approaches

1. **Competitions with a match count each (the owner's choice).** The count starts at 1 and falls as matches in that
   competition are confirmed, so later fixtures are right too.
2. Competitions only. Less to enter, but a one-match league ban would rule him out of every planned league match.

## What it does

- Each banned player has his own line on Match Selection, with a field that opens a list of competitions: a checkbox
  for each, and a number of matches beside a ticked one. The lines replace the button.
- What the owner says is kept by player, in its own file, so it holds across fixtures and imports.
- A player misses the first matches of each ticked competition, as many as its count, and can play in every other.
- With nothing said, he misses the next match that is not a friendly, as before, and his line asks.
- Confirming a match in a ticked competition that he did not start takes one off its count; unlocking it puts it back.
- An import in which FMRTE no longer shows him banned clears what was said. So does one after his counts have all run
  out in which FMRTE still shows him banned: that is a new ban, and the line asks again.
- The FA Cup and the Carabao Cup become competitions of their own, with the Cup's importance (60). "Cup" stays for the
  Community Shield and for matches saved before. Pasting fixtures gives an upcoming "Cup" match its own cup.

## This design's calls

- The list is always the league (by the name in Settings), the three European competitions, the FA Cup and the Carabao
  Cup; "Cup" and "Minor cup" only while an upcoming match is saved as one.
- "None of these" is a choice, since a U21 player's ban can be for a competition the first team is not in.
- The list opens as a popover, not a system menu, which would close at each tick. The plan is made again once, when
  the popover closes.
- A match the owner has chosen him for does not use up his ban.
- Holding a player back for a later match no longer counts one he is banned from.
- A ticked ban does not reach a match with no competition set; his line says so.
- What was said on a fixture with the old button is no longer read.

## Limits

- One ban served across several competitions together (some red cards) has no shared count: tick each, and correct them.
- With one competition served and another not, FMRTE's mark does not show a new ban in the first.

## Not wanted

Guessing the competition or the length from anything FMRTE gives; bans in friendlies.
