# Daayakattai Full Game Logic Alignment Audit Report
**Auditor**: `deepseek-v4-pro`  
**Date**: 2026-09-17 15:01:18  

We need answer audit Daayakattai implementation. Need produce comprehensive report. Need analyze deeply. Need inspect source code. We need be rigorous. Need identify bugs in Jodu etc. Need assess authentic Tamil Daayakattai rules. Need perhaps know game rules. Let's parse code and rules.

We need be careful: The provided code may have known bugs. Need audit checklist. Let's understand game.

Daayakattai / Dayakattai? Tamil game similar Ludo? 15x15 cruciform. Two cowrie? Actually Daayakattai uses 2 dice? Daayam? They use 2 long rectangular four-sided dice (0,1,2,3). Roll sum maps: 0+0=12, 0+1=1, 0+2/1+1=2, 0+3/1+2=3, 1+3/2+2=4, 2+3=5, 3+3=6. That code matches.

Authentic rules? Need recall. Daayakattai (Tamil) or Daayam? Similar Chaupar/Pachisi. Pieces start from home, enter with 1 (dayam) maybe also 5? Need verify. Many implementations: Need "Dhaya" (1) to enter; some maybe 5 can enter? Let's not overstate.

Need audit source.

First, geometry. Board 15x15 cruciform. Arms 3 wide, 6 long? Let's map. Board coordinates: Outer track listed. Need verify path length. OuterLength=56, totalPathLength=67, stepsToHomeEntrance=61.

Outer track 56 cells: Start at North tip (0,7) to East? They list clockwise. Need verify all consecutive Manhattan =1. I can check. Need verify no skips. Let's inspect list.

outerTrack indices:
0 (0,7)
1 (0,8) diff (0,1) OK
2 (1,8) diff (1,0) OK
3 (2,8) (1,0) OK
4 (3,8) OK
5 (4,8)
6 (5,8)
7 (5,9)
8 (6,9)
9 (6,10)
10 (6,11)
11 (6,12)
12 (6,13)
13 (6,14)
14 (7,14)
15 (8,14)
16 (8,13)
17 (8,12)
18 (8,11)
19 (8,10)
20 (8,9)
21 (9,9)
22 (9,8)
23 (10,8)
24 (11,8)
25 (12,8)
26 (13,8)
27 (14,8)
28 (14,7)
29 (14,6)
30 (13,6)
31 (12,6)
32 (11,6)
33 (10,6)
34 (9,6)
35 (9,5)
36 (8,5)
37 (8,4)
38 (8,3)
39 (8,2)
40 (8,1)
41 (8,0)
42 (7,0)
43 (6,0)
44 (6,1)
45 (6,2)
46 (6,3)
47 (6,4)
48 (6,5)
49 (5,5)
50 (5,6)
51 (4,6)
52 (3,6)
53 (2,6)
54 (1,6)
55 (0,6)

Check 55 to 56 wrap = 0 (0,7): diff (0,1), OK.
So outer track is 56 and consecutive Manhattan 1. Good.

But need compare to actual board drawing. UI isUnusedCorner skips rows <=5 col <=5 etc except junction? It draws cells for all non unused, skip center 6-8 x6-8. The outer track includes (0,7)-(0,8)-(1,8)... It skips unused corners, but note some outer track cells are in "top-right" unused? For row 0 col 8, row <=5 and col >=9? col 8 not >=9, so not skipped. Good. For (5,8), row<=5 col>=9? no. (5,9) junction, not skipped due exception. (6,9) row<=5? no. That's East arm top edge. OK.

Start gates: (5,7), (7,9), (9,7), (7,5). Are these correct? Outer track junctions? Top-Right junction (5,9), bottom-right (9,9), bottom-left (9,5), top-left (5,5). Start gates are adjacent to center, each in middle of arm near center. Example North start gate (5,7). Is that on board drawn? It's safe cross cell drawn. Good.

Outward leg: Player 0 path from (5,7) to (4,7),(3,7),(2,7),(1,7),(0,7). That's central runway along column 7 upward. Does outer track include these? OuterTrack index 0 (0,7) tip, index 55 (0,6), etc. But (5,7) is not outer track; it is inner gate. So outer leg includes inner gate to arm tip via central column. Then outer circuit starts at arm tip (outer index 0). Good.

For player 0 return: after 56 outer loop, returns to arm tip (0,7). In path generation, indices 62..66 from (1,7),(2,7),(3,7),(4,7),(5,7). Good.

But need verify indices: path length 67. index 0 = start gate. index 1..5 = outward runway five cells? Start (5,7) -> 4,7 index1 -> 3,7 index2 -> 2,7 index3 -> 1,7 index4 -> 0,7 index5. Then outer loop indices 6..61 (56 cells). Let's align: at index 5 is (0,7). For tipOuterIndex = armIndex*14 =0 for North. for s=1..56: path.add(outerTrack[(0+s)%56]). s=1 gives outerTrack[1]=(0,8). So index6 = (0,8), index61 = outerTrack[56? 0+56)%56=0] (0,7). So index5 and index61 both are same coordinate (0,7). Then return leg 62..66 = (1,7)...(5,7). So total path has duplicate tip at index5 and index61. Path step 61 (called stepsToHomeEntrance) is arm tip on return. Important: In path, index61 = (0,7). home gate index0, finish index66. Good.

For player 1, start (7,9) outward to (7,10),(7,11),(7,12),(7,13),(7,14) tip at index5. OuterTrack tipOuterIndex=14, outerTrack[15] after tip = (8,14) index6. 56 loop returns to (7,14) at index61. Then return leg to (7,13)...(7,9) index66. Good.

Safe cells: malaiCells includes 4 gates, 4 junctions, 4 arm tips, 5 center house? Center house: (6,6),(6,8),(7,7),(8,6),(8,8). Wait center 3x3: (6,6),(6,7),(6,8),(7,6),(7,7),(7,8),(8,6),(8,7),(8,8). They include only plus shape (cross) center: (6,6),(6,8),(7,7),(8,6),(8,8). They include 5 cells, not all 9. Board malaiCells comment "center house" and set includes 5. UI _drawCenterHomeSquare draws entire 3x3 as one square? It draws centerRect from rows 6-8 cols 6-8, but not individual cells. Center home maybe all 9 cells as house. Engine _canLandOn special-cases only coord == (7,7) return true, plus Board.isMalai for these 5. If a piece could land on other center house coordinates? Path doesn't include center house? Actually no path goes through center house? Start gates at (5,7),(7,9),(9,7),(7,5) are not center house. Return leg final (5,7), etc. Outer track does not enter center. So center house cells not on any path. So maybe irrelevant except canLand special? But piece.coordinate on finish = owner.fullPath[66], which is start gate, not center. So center house not used for movement. Fine.

Need verify malaiCells includes 4 arm tips, yes. Also start gates, junctions. Safe cells.

Now critical Jodu. In traditional Daayakattai, pair defense. Does authentic allow two friendly pieces same square? I believe yes, two pieces can stack and form "jodi" or "jodu" (pair) on a regular cell, making them safe from single opponent capture. Some rules: A single piece may not cut a pair; only another pair can cut? But code: `_canLandOn` for non-malai: counts teammate and opponent pieces at coord. If teammatePiecesCount > 0 return false; if opponentPiecesCount >= 2 return false; else return true. This prohibits friendly landing on any regular cell occupied by friendly piece. Thus a player can never form a pair on a regular non-Malai cell. But wait, can two friendly pieces occupy via capture? No, because team cannot land there. They start home, deploy. They can't land on teammate. So Jodu impossible on regular cells. Is this a bug? The code claims "Jodu" in checklist. In many rules, two friendly pawns can form pair. UI maybe supports stacking? But engine blocks. So bug: Major. Need assess authentic. Authentic Daayakattai indeed has "jodi" (pair), but maybe pair only on safe cells? Wait pair defense on regular cells is key. Let's recall.

But there may be nuance: In Daayakattai, two own pieces can stack? I need know. Many Indian games: In Ashtapada/Pachisi, multiple pieces can be on same square. In Chaupar, "jodi" or "giddi" pair? In Daayakattai specifically, "Jodi" usually allows two coins to sit together; enemy cannot cut a jodi. So yes.

Code _canLandOn: `if (Board.isMalai(coord)) return true;` means on any safe cell, unlimited stacking? It returns true before counting. So on malai, multiple friendly pieces can occupy same cell and no capture. So Jodu possible on safe cells, but not regular. But typical pair defense is needed on regular cells to prevent capture. Blocking on regular means no Jodu. This is bug.

Need verify if `teammatePiecesCount > 0` true for any teammate piece on regular. Yes. `_canLandOn` called for legal moves; if landing coordinate occupied by teammate, no move. So no pair.

Could also impact enemies: opponentPiecesCount >= 2 blocks landing, so enemy cannot land on pair. But pair cannot exist except on malai. So conditional partly moot.

Also capture code in applyMove: landingCoord != null && !Board.isMalai. It will cut all opponent pieces at coord (loop). It skips teammates. If two opponents there? pair? It would cut both if landing, but _canLandOn prevents landing if >=2, so not happen. But if there are two opponent pieces on regular? Could there be two opponents from same team? Doesn't matter; enemy can't form two? Opponent team maybe two players same team could stack? _canLandOn prevents same team stack too, so no. So opponentPiecesCount>=2 not relevant except malai? malai no capture, no landing check block; but no capture.

Need maybe mention `_canLandOn` returns true for malai before counting, allowing any number.

Next capture (Vettu). In applyMove:
- deploy sets piece to gate.
- moves piece.
- capture on active board squares: if landingCoord != null && !Board.isMalai(landingCoord). But what about landing on safe Malai: no capture. Good.
- But no capture on moving through? In Daayakattai, can you cut when passing over? Usually capture on final square only, not en route. Code only final.
- Does a cut grant extra roll? In code `extraRollGranted = cutPieces.isNotEmpty`, and set player.hasVettu = true. It grants further roll. Is cut granting extra roll authentic? In many versions, cutting grants another roll. There is separate "vettu" maybe "cut" token that unlocks inner track, not necessarily extra roll. Need inspect. Code says on capture sets hasVettu true. That's used as gate unlock: "Vettu" literally cut. In Daayakattai traditional, a player must cut at least one opponent piece before they can enter the inner home row? I think yes, "vettu" is a cut token; without vettu cannot enter inner track and must go around again. The code has hasVettu. Extra roll on capture? In many games, if you cut, you get another turn? Need verify. The code has bonus rolls for dice values 1,5,6,12. It also gives extra roll after capture (`_rollingPhase = true`) while dice bonus? Wait.

Let's examine turn mechanics.

Dice roll: `rollDice()` when needsRoll. It rolls. If roll.grantsExtra (1,5,6,12) then increments consecutiveBonus, if third -> forfeit (clear pending, no moves, advance). Else add roll and keep `_rollingPhase=true`, so they can roll again. If non-bonus, add roll and `_rollingPhase=false`, no more rolls.

So players roll initial until non-bonus, accumulating all bonus rolls plus final non-bonus. Then make moves using pending rolls. Once they make move, `applyMove` consumes one pending roll. If no pending rolls and no extraRollGranted -> advance. If cut -> extraRollGranted true, rollingPhase=true; so after move, they may roll again. But pending rolls could be empty. Good. If extraRollGranted and pending not empty? It sets rollingPhase true. Then user can roll more maybe while pending moves remain. Hmm: after capture, extraRollGranted true; turn hasn't ended. User could either make remaining moves? rollingPhase true means rollDice available. getLegalMoves still works if pendingRolls not empty. UI maybe. But if extraRollGranted and no pending rolls, must roll. OK.

Consecutive bonus count is reset on non-bonus roll? The code in rollDice: if non-bonus, `_consecutiveBonusCount=0`; but if has accumulated bonus rolls before, then final non-bonus resets but pending rolls stay. Then moves. If one of those moves cuts, `applyMove` sets `_consecutiveBonusCount = 0`. extraRoll. Fine.

Need verify dice roll distribution: The DiceRoll grantsExtra true for 1,5,6,12. In authentic, bonus values maybe 1 (Dhayam), 5 (Vaigal), 6, 12. Some rules: 1, 5, 6, 12 give extra turn. Is 5 included? "Veygal" maybe 5 is bonus? I think yes: 1, 5, 6, 12 get another roll. Some variants: only 1 and 5 and 12? 6 maybe? Need not flag unless known. Many Tamil Daayakattai: roll 1 (Daayam) gives extra turn, 5 (Veygal?) gives extra? The combination is: 0-0 = 12 (dhaayam? Actually "dhaayam" is 1? Wait "Daayam" means 1? Let's recall): Two cowries? In Tamil Dayakattai, dice called "Daayam" maybe sticks. Values 0,1,2,3. 0+0=12 is "Dhayam"? Hmm "Dhayam" means 1? Actually "Daayakattai" game uses "Daayam" - a roll of one? I know in Pallanguzhi? Let's not.

Need produce audit with possible authentic alignment. Need be fair: code's `grantsExtra` for 1, 5, 6, 12; three consecutive extra rolls forfeit. Is three-strike forfeit authentic? I need know. Many versions: If you roll a bonus (Dhayam, Vaigal, etc.) three times consecutively, you lose turn. In some games, three consecutive "Dhayam" kills turn. Code counts any bonus value among 1,5,6,12; could be mixed. It says three consecutive bonus rolls. Is that authentic? Might be not exact: only three consecutive "Dhayam" (1 or 12?) maybe? Need maybe flag uncertain.

Let's inspect UI excerpts truncated. Need audit integration with engine. We have only board painter excerpt, no widget turn controls. But can analyze some discrepancies.

BoardPainter references game.currentPlayer.teamId for active yard, but in engine Player.teamId not same as armIndex? For team modes, teamId can be 0,1,2,3 in different arms. In UI `_drawPlayerYards` uses `final activeTeamId = game.currentPlayer.teamId % 4;` and loops tId 0..3. That highlights yard of same teamId. Since teamId assignment in `_createPlayers`: fourPlayerTeams: players 0,1,2,3 have teamId 0,1,0,1; so activeTeamId can be 0 or 1. The loop highlights teamId yard. But yard positions are fixed tId 0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left. Teams may have two yards? In team mode, if current player 2 (team 0, South/Green arm), activeTeamId=0 highlights top-left yard (red), which is teammate's yard, not current player's yard. But maybe intentional to show team color. But the yard colors also use teamId color: tId. Current player's actual position (South yard) may not be highlighted. That might be UI issue if wanting current player's yard. However the current player might have team color; team color is same for allies. In 2v2, team Red includes North & South, but current teamId 0. UI highlights only top-left red yard, not South green? But South player's teamId 0, so its home pieces are drawn at homePieceOffset? In _drawPieces, for home: `homePieceOffset(boardRect, player.teamId, piece.id);` It passes player.teamId, not armIndex/id/team's yard? Wait homePieceOffset internally uses `final int teamId = playerId % 4;` but here argument is player.teamId, not player.id. For fourPlayerTeams: Player 0 (team 0) -> home offset tId 0 top-left. Player 2 (team 0, armIndex=2) -> argument teamId 0 -> home offset tId 0 top-left. That means South player's home pieces drawn in top-left yard (same team), not their own South yard. Is that intended? Maybe team players share a home yard? In team mode, partners may sit opposite? Usually in Pachisi, partners sit opposite (North-South), each has own yard, not shared. But fourPlayerTeams: players id 0 (team0 arm0 North), id2 (team0 arm2 South). Home pieces for both would draw in North yard because `player.teamId` passed. That looks like bug: should use player.armIndex or id? But maybe in team modes, team home pieces all in same yard? Need check. The engine Player has armIndex and start gates; pieces home. UI should draw home pieces in the player's yard, not team yard. It currently uses `player.teamId` instead of `player.armIndex` or `player.id`. Since `_drawPlayerYards` identifies yards by tId=0..3 color, and Player.armIndex often equals team color? In fourPlayerTeams: player 2 armIndex=2, teamId=0; UI draws home pieces in tId 0. That seems discrepancy.

Let's inspect _drawPlayerYards: activeTeamId = game.currentPlayer.teamId %4; loops tId 0..3. It uses tId for both position and color. The engine team colors: teamId maps to colors 0 red, 1 blue, 2 green, 3 purple. In fourPlayerTeams, players 0 and 2 teamId=0 red, players 1 and3 teamId=1 blue. UI yards only 4 colors positions; yards around board are one per quadrant. If player.teamId is used for active yard, player2's pieces in top-left, but player2's arm gate is (9,7) South. Home pieces are not placed in South yard. Could be a bug unless the UI intends all team members share one yard. In traditional team play, partners usually sit opposite and use their own colored quarters? Actually Chaupat/Pachisi 4 player team: partners sit opposite; each has own color? In 4-player teams, maybe two players per team, each sits opposite and has same color? Maybe they use same color (red) in both North and South yards, not one yard. The UI draws only one yard per tId, not per arm. So there are four yards, not eight. For 4 players (non-team), each has own yard. For team mode, opposing partners might share color but keep separate yards? But the board has 4 yards, each associated with arm/color. If player 2 is South, their yard should be South (bottom-right), but `_drawPlayerYards` uses tId colors; bottom-right tId=2 green, but player2 teamId=0 red. How to draw South yard red? Not supported unless color per player seat. The board drawing currently colors yard by `tId` not player's seat. So if North/South are same team red, both yards should be red? Probably yes. But code loops tId 0..3 and colors by teamColor(tId), so South yard always green, not red. Thus in team modes, coloring is wrong. But maybe fourPlayerTeams has teams Red vs Blue, partners sit adjacent? Wait check _createPlayers fourPlayerTeams: players 0(team0 arm0), 1(team1 arm1), 2(team0 arm2), 3(team1 arm3). So Team 0 occupies North and South. If using standard board, North and South are not same color? In standard Ludo, North and South are different colors, but partners could wear same team color? Actually board colored per side. If teams are Red vs Blue with North/South red and East/West blue, then South yard should be red in team mode. Code doesn't support dynamic yard colors. But maybe UI excerpt is not complete; maybe there is separate painting for player yards overridden elsewhere. We can flag as integration issue: Yard coloring/turn highlighting uses teamId not player seat, causing wrong home placement/active yard for partner players.

Need focus on engine more.

Potential bug in path generation outer path: "Every consecutive step has Manhattan distance = 1" Verified outerTrack. But player full path has consecutive from index5 (tip) to index6 outerTrack[tipOuterIndex+1] should be adjacent. Need verify for each arm. likely yes.

But there is a conceptual bug in path indexing vs stepsToHomeEntrance. `stepsToHomeEntrance = 61` (arm tip on return), comment "Index of arm tip on return". They call `atGate => outer && _pathStep == 61`. Good.

But `Piece.innerIndex` getter:
```
int get innerIndex => _pathStep >= 61 ? _pathStep - 61 : 0;
```
But pathStep 61 corresponds to tip, innerIndex 0. Steps 62..66 => innerIndex 1..5. But UI/various might expect innerIndex 0..4? Need see maybe. Not critical.

`Piece.outerIndex` getter:
```
if (state != outer && state != inner) throw ...
final coord = coordinate;
if (coord != null) {
  final idx = Board.outerIndexAt(coord);
  if (idx != null) return idx;
}
return (owner.startOuterIndex + _pathStep) % Board.outerLength;
```
Issues: If piece state is outer/inner and coordinate in inner return runway or outward leg not on outerTrack, outerIndexAt returns null, then fallback. For state outer pathStep <=5 outward leg, return formula maybe owner.startOuterIndex + pathStep. But for return leg index62+, coordinate not on outerTrack, fallback formula with pathStep 62..66 -> returns (start + 62) % 56 = start+6, not actual outer index. Could cause UI legal target? Maybe not used heavily.

But there is a bug in `getMovePath` for looping when no vettu:
```
else {
 // Looping outer track when no Vettu
 for (int s = 1; s <= rollValue; s++) {
   final step = startStep + s;
   final actual = step > 61 ? 5 + (step - 5) % 56 : step;
   path.add(player.fullPath[actual]);
 }
}
```
But only when endStep > startStep? If target is loopStep and need path; In legal move generation for no vettu, `loopStep = 5 + outerOffset`, targetIndex = loopStep. If targetIndex > startStep usually. For startStep near 61, targetStep = 61 + roll > 61; outerOffset = (targetStep -5)%56 = (56+roll)%56 = roll; loopStep =5+roll. If rollValue maybe less than? For startStep=61 roll 6 => targetStep 67, outerOffset=(62)%56=6, loopStep=11; endStep (targetIndex=11) < startStep? Wait from startStep 61 to loopStep 11: endStep > startStep false (11 < 61). Then `getMovePath` else branch: for s=1..roll, step=61+s, actual = step>61 ? 5+(step-5)%56 : step. For s=1 step62 actual=5+(57%56=1)=6 -> path index6 (0,8). s=2 step63 actual=5+2=7 -> (1,8) etc. So it draws correctly. Good. But if targetIndex > startStep when startStep less, simple loop. `_legalMovesForPiece` has odd logic:
```
if (piece.pathStep <= 61 && targetStep > 61) {
 if (hasVettu) {
  if (targetStep <=66)...
 } else {
  final int outerOffset = (targetStep - 5) % 56;
  final int loopStep = 5 + outerOffset;
  ...
 }
} else if (targetStep <= 66) { ...}
```
For no vettu and starting at step 61 with roll 6, targetStep=67, outerOffset=(62)%56=6, loopStep=11. That means it does not go to 61? It effectively wraps to index 11 after crossing gate. Need verify with path trajectory: Path index5=tip (0,7), indices 6..61 outer loop. If at index61 (tip) and need move 6, should next steps be index6..11 (since after tip, loop again). That is correct: from tip, next is outerTrack[1]=(0,8) index6, etc. loopStep=11. Good.

But for no vettu at step60 (outerTrack index55? Actually step60 coordinate (0,6)), roll1 targetStep61; condition targetStep >61 false because 61 not >61. else if targetStep<=66: targetCoord at step61. kind outerMove? targetStep 61 not >61, so MoveKind.outerMove. `_advanceTo` sets pathStep=61, state = inner? `_advanceTo`: if >=66 finished; else if >=61 inner; so state becomes inner. But `atGate` says state == outer && pathStep==61; but `_advanceTo` state inner. So after moving onto gate, state becomes inner, not outer. That is fine. Then next moves from inner state with pathStep=61. `_legalMovesForPiece` for inner state uses same logic. Without vettu and targetStep>61, it loops. Good. With vettu, it can advance 62..66. But note `piece.pathStep <= 61 && targetStep > 61`, if `hasVettu` false loops. If hasVettu true and targetStep>66? targetStep<=66 check, else no legal. So exact roll needed to finish? If at pathStep61 and roll 5 -> target 66 finish. Good. If at pathStep62 and roll 6 -> target 68 >66 no legal (can't overshoot). Good.

But there is potential bug: If no vettu and at start return leg? Not possible because without vettu cannot go beyond 61? Actually `_legalMovesForPiece` else if targetStep<=66 applies for pathStep>61? Wait condition `if (piece.pathStep <= 61 && targetStep > 61) ... else if (targetStep <=66)`. Suppose piece is inner pathStep 62 (must have had vettu to get there, but hasVettu is permanently true once set). If hasVettu true, first condition pathStep<=61 false (62), else if targetStep<=66 -> can move. Good. If a piece somehow enters inner without vettu? Not possible due gate lock. `hasVettu` permanent once cut. OK.

But `hasVettu` is boolean on player, never reset. Authentic perhaps need one vettu per piece entering? In some rules, each piece needs its own vettu? Or player has vettu token? Need discuss. The code `hasVettu` is player-level, once cut unlock all future entries. But likely authentic: You need to have captured at least one opponent piece during your turn to enter home. After entering, vettu consumed? Some rules: Each piece must cut separately? Need verify. There is a known rule in Dayakattai: Without "vettu" (cut), a piece cannot enter the inner line. Once a player has cut once, the vettu is "opened" for that piece? It may be one-time token per piece; after using to enter, consumed. The code doesn't consume; it remains true, so all subsequent pieces enter freely. That might be misaligned. Need investigate.

Let's recall Tamil Dayakattai rules:
- Board has 15x15, each player has 4 coins.
- Need roll 1 or 5 to enter coin.
- Coins move from home to center. The middle lane has "Vettu" gate? At the end of outer circuit, there is a "vettu" (cut) square at the mouth. To enter the inner lane (homecoming) a player must have "vettu" - i.e., must have cut at least one opponent coin. If hasn't, coin must go around the outer loop again. Once a player gets vettu by cutting, the player can enter. But maybe the vettu is stored per player, and one cut allows all coins to enter? Some sources: "A player can enter the inner pathway only after cutting at least one opponent coin. The vettu may be used for each coin"? Hmm.

Let's search memory. I know in "Daayakattai" (Tamil board game), there is concept "Vettu" means cut. "Vettu pona dhaan veetuku poga mudiyum" - only after cutting can you go home. It might be per token: each coin has a "vettu" (cut) requirement? I think each piece must have done a vettu to enter the home stretch. But some implementations have a "vettu" flag per player: once you cut, you are eligible. Let's see code comment: `hasVettu` in Player. That's their design. We can flag as potential misalignment if authentic requires per-piece/per-turn consumption. But need not overstate if uncertain. We can mention as Major/Uncertain: Player-level vettu not consumed; verify against rule variant.

Critical: `_canLandOn`: safe cells returned true before checking occupancy. But on Malai, multiple opponents can coexist safely? In many games, safe cells allow multiple pieces and no capture. Yes.

Now bonus rolls & turn forfeit:
`rollDice`: if roll.grantsExtra:
- increments _consecutiveBonusCount
- if ==3, forfeit: clear pending (including prior bonus rolls) and set rollingPhase false, advance player, return roll. It does not add third roll. So if a player has rolled two bonus rolls then third bonus, all three bonus rolls are forfeited, including possible moves. Is authentic? Some variants: if you roll three consecutive "Dhayam", all your pieces are "burned"? Or just your turn forfeited? Need maybe flag.

But here `_consecutiveBonusCount` is reset to 0 on a non-bonus roll. What if player rolls bonus, non-bonus, then uses pending moves; next turn after cut? Not relevant.

Need analyze turn state after third consecutive bonus: They forfeit and `_advanceToNextPlayer()` immediately. The returned TurnResult? rollDice doesn't return TurnResult. It returns roll. It doesn't clear `_pendingRolls` of previous moves? It clears. But note `_pendingRolls` may have accumulated prior two bonus rolls; clear. Good. But `_rollingPhase=false` before advance. `_advanceToNextPlayer` sets `_rollingPhase=true`. Good.

Potential bug: `_consecutiveBonusCount` not reset at start of turn? `_advanceToNextPlayer` sets `_consecutiveBonusCount=0`. Good.

Potential bug: `rollDice` after non-bonus sets _consecutiveBonusCount=0. But if there are pending bonus rolls accumulated, after making moves and ending turn, `_advanceToNextPlayer` resets again. Fine.

Now Dice _computeValue: 
- (0,0)=12
- (0,1 or 1,0)=1
- (0,2 or 1,1 or 2,0)=2
- (0,3 or1,2 or2,1 or3,0)=3
- (1,3 or2,2 or3,1)=4
- (2,3 or3,2)=5
- (3,3)=6
This is correct if dice have values 0,1,2,3 and sum to 0,1..6? Wait sum of two 0-3 gives 0 to 6. But they map 0+1=1, okay; 0+2 sum=2? but they map 0+2 to 2; 0+3 sum=3; 1+1 sum=2; yes. 1+2 sum=3; 1+3 sum=4; 2+2=4; 2+3=5; 3+3=6. 0+0 sum=0 mapped to 12. So it's not exactly sum; 0+0 special 12. That matches "dhayam" maybe? The enumerations are complete and mutually exclusive. Good.

But `grantsExtra` true for 1,5,6,12. Is value 1 from 0+1 or 1+0, value 5 from 2+3 or 3+2, value 6 from 3+3, value 12 from 0+0. Good.

"Roll banking": The engine requires players roll all bonus rolls first? Actually yes, rollingPhase remains true after bonus roll; user has option to roll again or maybe make moves? `getLegalMoves()` returns moves if pendingRolls not empty regardless of _rollingPhase. But `rollDice()` can be called if _rollingPhase true. So after a bonus roll, player could choose to make a move with that roll instead of rolling again. But comment says "Players roll all bonus rolls first (accumulating rolls in _pendingRolls) and then allocate moves". Is that enforced? No: `needsRoll` is _rollingPhase && !isGameOver; after bonus, _rollingPhase=true, pendingRolls contains one. A UI could either offer roll or move. If it offers move, player can consume the bonus roll before accumulating subsequent bonus rolls. Is that allowed authentic? In many games, if you roll a bonus, you immediately roll again, but you can choose to move first? Usually you roll, move, and if bonus you roll again; but code "banking" may be questionable. The engine does not enforce "roll all bonus rolls first"; it just keeps rolling phase true. It allows moves based on pendingRolls using `getLegalMoves` even while rollingPhase true. But maybe UI only calls rollDice until phase false, then moves. Need inspect UI truncated not enough. Could flag as design concern: roll banking not strictly enforced by engine; but not necessarily bug if UI controls.

Actually `needsRoll => _rollingPhase && !isGameOver`. If _rollingPhase true, UI likely shows roll button. It may not show moves until needsRoll false. But getLegalMoves doesn't require _rollingPhase false. If UI does not expose moves while rolling phase, then okay. Since not in excerpt, we can't confirm.

Need think about `getLegalMoves` when `_pendingRolls` is empty. If extraRollGranted after capture, `_rollingPhase=true` but pending rolls empty; getLegalMoves returns const [] because pendingRolls empty. Must roll.

Potential bug in `_isLegal`: `getLegalMoves().contains(move)` uses Move equality includes rollValue. When move from getLegalMoves has rollValue. `applyMove` with consumedRollValue maybe. Fine.

Potential bug: `getLegalMoves` with specificRollValue. It generates legal moves for that roll value but doesn't check if roll value is actually pending. If called elsewhere maybe okay. `applyMove` checks pending. Fine.

Potential bug in `applyMove` consume roll:
```
if (consumedRollValue != null) {
 final index = _pendingRolls.indexWhere((r) => r.value == consumedRollValue);
 ...
} else if (move.rollValue > 0) { ... }
else { rollToConsume = _pendingRolls.removeAt(0); }
```
If move has rollValue = 0? All moves have rollValue positive? deploy uses rollValue param. Good.

After consumption, it places piece, then capture. But critical: If landing on a safe Malai cell, no capture; if regular, it captures all opp pieces. It does not check if landing coord is occupied by a teammate (should be illegal due _canLandOn except malai). Good.

But bug: `_canLandOn` for deploy target start gate (malai) returns true even if occupied. So multiple pieces can deploy onto same start gate, forming pile. That is safe. Fine.

Potential bug: In `applyMove`, capture is performed after piece.advance. It checks `!Board.isMalai(landingCoord)`. But landingCoord could be start gate finish (malai) so no capture. Fine.

Potential bug: Cut detection only for pieces not home/finished. If enemy piece finished (sitting at its end gate) can be cut? Code excludes finished from cut check. In authentic, finished pieces are safe. Good.

Potential bug: In `_canLandOn`, it counts only pieces with coordinate == coord. For opponent pieces at same coordinate, if one is finished? coordinate finished is endGate (same as start gate, which is malai), but _canLandOn returns true for malai anyway. For regular, finished not there.

Potential bug: `Piece.coordinate` for state outer/inner clamps pathStep to 0..66. But `_pathStep` can become 67? `_advanceTo` clamps. getMovePath can compute step >61 and index actual mod; but doesn't set pathStep. Fine.

Potential bug in _generatePlayerPath: For outer path, for indices 6..61 using `for (int s=1; s<=56; s++) path.add(outerTrack[(tipOuterIndex + s) % outerLength]);` This includes outerTrack[tipOuterIndex] (the tip) at s=56. So path index61 = tip. Does it skip the first cell after tip? s=1 gives tip+1. Good. But it means the path index6 is step 1 along outer. index5 and index61 are same. Good.

Now rank/win logic.

`_checkWinner`:
```
final activePlayers = _players.where((p) => !p.allFinished).toList();
if (activePlayers.length <= 1) {
  if (activePlayers.length == 1 && !finishedRankings.contains(activePlayers.first.id)) {
    finishedRankings.add(activePlayers.first.id);
  }
  return finishedRankings.isNotEmpty ? _players[finishedRankings.first].teamId : 0;
}
for teamId ... if teamPlayers.every(allFinished) return teamId;
return null;
```
Issues:
- In individual mode (twoPlayer, threePlayer, fourPlayer?), does `activePlayers.length <=1` trigger winner only when one active player left. In twoPlayer, when one player finishes, activePlayers length 1 -> returns winner. In three/fourPlayer individual, it waits until only one active player remains, meaning last player automatically ranked first? Actually if 4 players individual, when first player allFinished, activePlayers length 3, no winner. Team loop checks team of one player? In individual mode, teamId equals player id (for fourPlayer: each player unique teamId). teamPlayers where p.teamId==teamId has one player. It checks every allFinished. For first finished player, teamPlayers.every true => returns teamId immediately. Wait the loop iterates all teamIds. For individual mode, teamId unique per player. If player 0 finishes, teamId 0, teamPlayers includes only player 0 and allFinished -> returns 0. So game ends as soon as any player finishes, which is wrong for 4-player individual. But is GameMode.fourPlayer teams or individual? The game mode enum has fourPlayer (probably individual). In `_checkWinner`, because teamId is same as id for individual, it prematurely ends when one player finishes. Hmm but maybe team loop should only apply for team modes, or teams could have multiple players. For twoPlayer/threePlayer/fourPlayer, teamId is unique id, so first player finishing triggers winner, not remaining rankings. But maybe desired? In normal Ludo individual 4 players, last player? Actually game ends when one player finishes and the rest are rankings? In Daayakattai individual maybe winner is first to finish all coins; then game can continue for rankings? The engine has multi-stage rankings. But code returns `_winningTeamId` when one team all finished. In individual with unique teamId, first finishing triggers game over. Then `finishedRankings` may not have others. But maybe if mode is individual, winner is first to finish and game ends. Yet `finishedRankings` comment says "Ordered list of player IDs in order of completion (1st, 2nd, 3rd, ...)" suggests multiple. But win check returns on first. In team modes, a team may consist of 2+ players, so not first player. In individual modes, maybe they still want first-place only. But rankings may be irrelevant.

Let's see `_checkWinner` activePlayers<=1 fallback for team modes: If all but one player finished active, it adds last active, then returns finishedRankings.first.teamId (first finisher's team). That is for team mode where last active player might be on losing team? Wait if 4-player teams: Team A has player0,2; Team B player1,3. Suppose player0 allFinished, player1 allFinished, player2 allFinished, player3 active. activePlayers length 1 (player3). The fallback adds player3 to rankings, then returns `_players[finishedRankings.first].teamId` = team of first finisher (probably team0). If first finisher team0, team0 wins, even though Team B still has active player and Team A all finished? Actually team0: players0 and2 allFinished; team1: player1 finished but player3 active. Team0 has all finished, so second loop for teamId 0 would have returned team0 earlier. But after player0 and player2 finish, team loop would have triggered immediately when both were allFinished, so active player3 fallback won't happen. But if team0 all finished, winner team0. So okay.

But bug: In individual mode `_checkWinner` should not check team loop before activePlayers length? Let's examine with GameMode.fourPlayer (individual). teamIds: 0,1,2,3. Each team has one player. If player0 finishes all four coins, activePlayers length 3. Team loop for teamId0 returns 0. Game over. That means in 4-player individual, game over when first player finishes. Is that intended? Likely not. The mode name "fourPlayer" maybe an independent 4-player game, victory first to finish; subsequent rankings not needed. But `finishedRankings` added player0; game over. Could be okay if the game's design only tracks winner. Yet `_checkWinner` activePlayers<=1 fallback adds only if activePlayers length<=1; in individual, activePlayers length never gets to <=1 because loop returns on first. So rankings beyond first never computed, except perhaps if two or more finish simultaneously. Could be a bug if "multi-stage rankings" required by checklist. The checklist explicitly asks multi-stage rankings. In individual mode, it fails to rank 2nd/3rd/4th because game over at first finisher. However many game rules end when first player finishes. But checklist asks rank all. We can flag.

Also more critical: `_checkWinner` team loop doesn't distinguish team size. In fourPlayerTeams, teamId 0 and 1, fine. In sixPlayerTeams, teams 0,1,2 with 2 players each, fine. In eightPlayerTeams, teams 0,1,2,3 with 2 each, fine. In twelvePlayerTeams, teams 0,1,2,3 with 3 each. Fine. But in twoPlayer, teamId 0 and1; if player0 finishes, active length1 fallback? The code first activePlayers length? If player0 finishes, activePlayers length 1 => fallback returns finishedRankings.first.teamId =0. Team loop not reached. Fine. In threePlayer, if player0 finishes, active length2, team loop teamId0 returns 0. Game over. So 3-player individual also first finisher wins. Could be maybe intended.

Potential bug: `_checkWinner` in team mode if two teams finish simultaneously? It returns first teamId in set maybe not deterministic? In team loop, if all team players finish at same time after one move? A move finishes one player, not entire team maybe. But if one move finishes last piece of player and another player on same team was already finished -> team all. Good.

Now ranking update: in `applyMove`:
```
if (player.allFinished && !finishedRankings.contains(player.id)) {
  finishedRankings.add(player.id);
}
_winningTeamId = _checkWinner();
```
If second/third players finish after game over? Game over prevents moves. So no further.

Potential bug: `allFinished` includes pieces in finished state. Good.

Now Path counting: "totalPathLength = 67 // 0 to 66". Good.

But in `_generatePlayerPath`, index0 = start gate (5,7), index5 tip, index6..61 outer, index62..66 return. At step66 same start gate. That means total steps from start to finish is 66. But is authentic 67? Some games count start as 0 and finish at 66. Fine.

Potential bug: `stepsToHomeEntrance = 61` comment "Index of arm tip on return"; but `hasCompletedLoop => _pathStep >= Board.stepsToHomeEntrance`. For pathStep 61, true. But `atGate` requires state outer and pathStep ==61; `_advanceTo` sets state inner for >=61. So atGate never true for pieces after `_advanceTo`. `atGate` may be unused. But `hasCompletedLoop` true at inner. Fine.

Potential bug: `Piece.outerSteps` compatibility alias returns `_pathStep`, but if inner pathStep>61, outerSteps >56, maybe UI uses outerSteps? Not sure.

Need inspect board UI excerpt for discrepancies.

DaayakattaiBoardGeometry.cellCenter uses coordinate.x as col? In engine BoardCoordinate(x,y), comments say North gate = (5,7). Board coordinate used `BoardCoordinate(5,7)` and cellCenter(row, col) called with coord.x, coord.y? In UI `_drawPieces`, `cellCenter(boardRect, coord.x, coord.y)`. But `cellCenter` signature is row, col. They use x as row, y as col. Is that consistent with board coordinates? Board outer track uses (row, col) likely. StartGate (5,7) means row 5 col7. cellCenter(row=5, col=7) correct. So x maps to row, y maps to col. Good.

But `homePieceOffset` uses playerId % 4? It takes `playerId` parameter but in _drawPieces they pass player.teamId. As noted.

`DaayakattaiBoardGeometry.isSafeCrossCell` matches safe cells. Good.

`_drawGridCells`: Safety color mapping:
- North tip/gate: (0,7),(5,7) red.
- West tip/gate: (7,0),(7,5) purple.
- East tip/gate: (7,9),(7,14) blue.
- South tip/gate: (14,7),(9,7) green.
- Corner junctions dual colors.
Safe cross cells also include? isSafeCrossCell includes corner junctions, gates, tips. Good.

But `isUnusedCorner` skip: top-left row<=5 col<=5 except (5,5); it skips (5,6)? Wait row5 col6? row<=5 && col<=5 false because col6 >5; so (5,6) not skipped, drawn. OuterTrack index50 (5,6) yes. Good. (0,6) drawn. Fine. Top-left unused also skips (0,5)? row0 col5 <=5, yes skip. Good.

Now UI movement highlighting maybe truncated. Need not.

Potential engine bug: Game modes 6/8/12 team players. `_createPlayers` includes multiple players per arm with same armIndex. For sixPlayerTeams: players 0 (team0, arm0), 3 (team0, arm0). So two players share same arm/start gate. Is that valid? In Daayakattai with multiple players per team, maybe multiple players can occupy same arm? The board has only 4 arms and 4 gates. Having two players at same arm may cause pieces from same team same yard/start gate; they could form pairs more easily. But maybe 6/8/12 player team modes are not authentic; code supports large teams by placing multiple players on same arm. Is that a misalignment? Could flag: 6/8/12 team modes unsupported by traditional board (only 4 gates), overlapping start gates cause congestion and team stacking; not authentic but maybe optional.

Let's think about authentic player count: Daayakattai is usually 4 players (each with 4 coins) or 2 players. Some variants 4 players in teams 2v2. The code has 7 modes, but traditional board has only 4 gates. 6/8/12 team modes might be custom. We can note as extension not authentic, potential issues with start gate collision.

Now specific bugs from checklist:

1. Jodu: `teammatePiecesCount > 0` prohibits friendly pair on regular cells. Need confirm code: yes. This is likely critical/major because authentic Jodu pair defense. It also contradicts capture logic `opponentPiecesCount >= 2`. But they might perhaps intentionally not allow stacking? However checklist asks "In traditional Daayakattai, two friendly pawns can form a pair (Jodu)". So definitely a bug. Need identify exact line: daayakattai_engine.dart `_canLandOn`:
```
if (teammatePiecesCount > 0) return false;
if (opponentPiecesCount >= 2) return false;
return true;
```
Should be:
```
if (teammatePiecesCount >= 2) return false; // or allow up to 2
if (opponentPiecesCount >= 2) return false;
return true;
```
Maybe allow landing on own single to form pair; perhaps if teammatePiecesCount >=2 return false (max pair size 2). Also if opponentPiecesCount==1 and teammatePiecesCount==1? Can you land on a cell occupied by one friend and one enemy? Traditional? If friendly piece there, can a second friend land to form pair and cut the enemy? Capture on landing would need cut enemy; if cell has one enemy and one friend, when friendly second lands, it should cut enemy and form pair. But _canLandOn currently sees opponentPiecesCount=1, teammatePiecesCount=1. If we change to allow landing if teammatePiecesCount <2, it would return true; applyMove captures opponents and leaves friend pieces. Good.
If opponentPiecesCount>=2 (enemy pair) and teammatePiecesCount=0, landing blocked. Good.
If teammatePiecesCount>=2, no more.

Potential capture of Jodu: In many variants, an enemy pair cannot be cut by a single piece, but maybe by another pair? Code blocks single landing on opponent pair. It does not support moving a pair as unit to cut a pair. Need mention.

2. `hasVettu` gating: When no vettu and piece reaches gate, legal move generation forces another outer lap. Good? Need verify `hasVettu` set on any cut. But need check if no vettu and piece already at step61 with roll that exactly would finish? It loops. Good.
But there is subtle bug: The vettu lock condition `if (piece.pathStep <= 61 && targetStep > 61)` only triggers when crossing gate. If a piece has no vettu but is already at pathStep >61? It can only get there if hasVettu or via debug. So fine.

3. Vettu player-level not consumed: If player has vettu, all future pieces can enter, possibly misaligned. Need flag.

4. Roll bonus/consecutive forfeit maybe.

5. Board geometry: Need verify outer track clockwise "North -> East -> South -> West -> North". The outerTrack starts North tip, moves right/down? Let's trace: North tip (0,7), then (0,8) (right), then down (1,8)... to top-right junction (5,9), then right along East top to East tip (7,14), then down then left along East bottom to bottom-right, then down along South right? (9,8) to (14,8), South tip, then up left etc, then left/up to West, then right/up to top-left, then up along North left to (0,6), then tip. Is this clockwise? Coordinate system row down, col right. From North tip, moving right along top edge to East is actually from top center to top-right, then down, that's clockwise around center? If north is top, east right, moving right along top border then down along right border is clockwise. yes.

Need verify `playerFullPaths` for each arm start positions and outer entry orientation:
- Player 0 North: outward leg from (5,7) up to tip. At tip, they enter outer track at outerTrack[0]? Wait path index5 tip; for loop starts s=1 -> outerTrack[1] = (0,8), moving right along top edge. Is that clockwise? For a piece at north tip, the clockwise direction along outer track could go right toward east or left toward west? The outerTrack list from north tip goes right (0,8) and then around clockwise. In a board with clockwise direction, if you face center? Typical movement may be clockwise (north->east->south->west). So from north tip, to go clockwise around board, should go eastwards (right) along top edge? Imagine circle center, north point, clockwise direction goes east (right) at top. Yes. Good.
- Player 0 return: after 56 loop, returns to north tip, then inward leg down to start gate. Good.

Potential issue: Player 1 (East) outward leg from (7,9) to (7,14) right. Then enters outer track at outerTrack[15] = (8,14) (down along east bottom). But if moving clockwise, from east tip (rightmost), clockwise direction goes south (down). Yes. Good.
Player 2 South: outward down to (14,7). Then outerTrack[29] = (14,6) (left along south bottom). Clockwise from south tip goes west (left). yes.
Player 3 West: outward left to (7,0). Then outerTrack[43] = (6,0) (up along west top). Clockwise from west tip goes north (up). yes.

Good.

Potential issue: Path index6 for each player is not tip+1? For Player 0 tipOuterIndex=0, s=1 -> 1. For player1 tipOuterIndex=14, s=1 ->15. Yes. So path index6 is outerTrack tip+1. But outward leg index5 is tip. Then index6 is one step along outer. Good.

Now geometry length: Outward leg from start gate to tip: 5 steps? Start gate (5,7) to tip (0,7) has Manhattan distance 5. At indices 1..5, yes. Good. Return leg tip to start gate 5 steps, indices 62..66. Good.

Now outerTrack length 56 = 4 arms *? Let's calculate perimeter of cross shape. The board arms 3 wide, 6 long. Outer perimeter cells? 15x15 unused corners. Perimeter square border has 15*4 -4 corners =56? Actually outer border of 15x15 has 56 cells (since corners count in border? 15*4-4=56). But board is cruciform, not full square; outer track includes only cruciform perimeter. The list has 56. Good. Does it include all outer boundary cells? Let's check: The cruciform boundary is from North tip down side? It includes top edge? Actually outerTrack from (0,7)->(0,8)->(1,8)->... This is inside the top-right unused? Wait the outer boundary of cruciform along top from North tip to top-right junction is along cells: (0,7),(0,8),(1,8),(2,8),(3,8),(4,8),(5,8),(5,9). Yes length 8? Normally arm length from center to tip: 6? Start gate (5,7) to tip (0,7) is 5 steps plus gate? Outer top edge length 7 cells maybe. The list seems plausible.

But wait `outerTrack` includes (5,8) and (5,9); That's along row5 col8 to col9. In UI isUnusedCorner top-right: row<=5 && col>=9 except (5,9). So (5,8) drawn, (5,9) drawn. Good. Then from (5,9) to (6,9), (6,10)... (6,14), (7,14). Good. So outer boundary includes row6, not row7? East arm top edge is row6 col9-14. In the board, central rows 6-8 are center home? The grid has center rows 6-8 and cols 6-8 skipped for center. East arm top edge at row6 col9..14 is adjacent to center? Row6 col9 is just right of center top row; yes drawn. Good.

Now safe cells/malai: includes junction (5,5) etc. But what about corner junction cells like (5,9) are also safe in UI. Good.

Now bug in `outerIndexAt`: It searches only `outerTrack`. For coordinate (5,7) start gate (not outer), returns null. For path returns. Fine.

Potential bug in `Board.coordinateAt(int outerIndex)` returns outerTrack[outerIndex % outerLength]. It doesn't handle negative mod; not needed.

Potential bug in `_canLandOn` special center (7,7) true, but if coord is other center cells, Board.isMalai handles 5 cells. The center house doesn't matter. Good.

Now exact rules of authentic Tamil Daayakattai:
Need perhaps enumerate:
- Board design, movement direction: In Daayakattai, each player enters from their "start" cell and moves anti-clockwise? Hmm I think movement around the outer track may be clockwise or anti-clockwise? Need verify. Code chooses clockwise (North -> East -> South -> West). Is that authentic? In many Indian games, movement is clockwise? Let's recall Pachisi: movement around board is counter-clockwise? Chaupar: perhaps clockwise? Daayakattai maybe clockwise? Need not flag unless known. The checklist says "clockwise (North -> East -> South -> West)" they assert. The code aligns. Good.

- Entry rule: There is "Dhaya" roll 1 to enter. Some games require roll 1 only, not 5. Code allows 1 or 5. Is that authentic? The code comment says "Home pieces deploy on 1 (Dhayam) or 5 (Vaigal)". Is 5 also entry? I recall in Daayakattai, you can enter a coin with 1 or 5. Yes likely.

- Bonus rolls: Roll 1, 5, 6, 12 grant extra turn. If roll 1 three times, lose turn? Some.

Need possibly search memory: In "Dayakattai" game:
- There are four players, each with 4 coins.
- Need "Daayam" (roll 1) to enter a coin. "Puli"?
- Rolling 5 (Vaigal) also lets you enter and gives another roll.
- Rolling 12 (Dhaayam?) gives one extra turn? Hmm.

But need not perfect, but we can grade with caveats.

Let's inspect more for bugs.

Critical: `_createPlayers` uses `coinsPerPlayer.clamp(4, 6)`. In constructor, `coinsPerPlayer` parameter default 4; clamp 4-6. Good. But `_createPlayers` called with `coinsPerPlayer.clamp(4, 6)` while Player `coinsPerPlayer` default 4. Good.

But team IDs in `sixPlayerTeams`:
```
make(0,0,0), make(1,1,1), make(2,2,2),
make(3,0,0), make(4,1,1), make(5,2,2)
```
So team 0 has player0 and3 on same arm0. team1 players1 and4 arm1. team2 players2 and5 arm2. team3 arm3? Actually teams only 0,1,2, arm3 unused? yes. This is odd: 6-player teams with 3 teams of 2, each team assigned to one arm, two players share same arm. Not authentic. Could flag as custom.

Similarly eightPlayerTeams: 4 teams of 2, each team two players same arm. Twelve: 4 teams of 3, same arm. So all players in a team start same gate. That likely creates home congestion and team pair issues; not traditional.

Potential bug: When multiple players share start gate, `_canLandOn` treats teammates can't land on same regular, but start gate is malai so can stack. Fine.

Now `hasVettu` is per Player; in team mode, multiple players same team separate hasVettu, okay.

Potential bug: `_checkWinner` in team mode with teams that share arm? Fine.

Now relevant: Board's `malaiCells` includes "4 Arm inner gates" and "center house" but not all safe? Are all start gates safe from capture? `_canLandOn` returns true for malai, so yes. But deploy can happen even if opponents there, no cut. Authentic? Start gate safe, yes.

Potential bug: In `_canLandOn`, if coord is `BoardCoordinate(7,7)` return true. But `Board.isMalai` already true for (7,7) since in malaiCells. The special line is redundant but okay.

Potential bug: On regular cell, an opponent can land on a single friendly piece and cut it. Yes. But if a friendly piece is on regular with one opponent? Could happen? Let's see cannot land on teammate cell because _canLandOn returns false, but what about if someone is cut? Actually if a friendly piece and an opponent piece occupy same regular cell? Could that happen? Suppose Player A lands on Player B's piece, captures them. After capture, only A's piece remains. No mixed. But if an opponent lands on a cell with a friendly piece? _canLandOn opponent sees teammatePiecesCount for opponent's team; friendly piece is opponent for them. It can land if opponentPiecesCount (friend) =1 and no opponent teammate. applyMove captures friend. So no mixed two teams on same regular except maybe if two enemies from different teams? A cell could have pieces from two different teams? Could that happen? If team A and B both? Let's imagine Player A has piece on regular cell. Player B cannot land if same team? no. Player C (different team) can land and capture A, then C remains. If later Player D (different team) can land and capture C. So one occupied at a time. No mixed.

Now question about Jodu strength: If pair exists (two friendly pieces), enemy single cannot land because opponentPiecesCount>=2. But if enemy pair (unlikely) could land? Code blocks opponentPiecesCount>=2 regardless. So no capturing pair. Authentic might allow pair to be cut only by another pair, but engine doesn't implement pair moves. We can note as not supported.

Now look at UI board painting with "validPieceKeys" and moving logic truncated. There is comment about "moving piece physical cell-by-cell hopping along waypoints" maybe. Not enough.

Need maybe derive `homePieceOffset` bug. Let's analyze thoroughly.

`homePieceOffset`:
```
double cornerCenterX/cornerCenterY;
final int teamId = playerId % 4;
switch(teamId) {
 case 0: Top-Left corner
 case1: Top-Right
 case2: Bottom-Right
 case3: Bottom-Left
}
```
It positions based on playerId % 4. In _drawPieces, they pass `player.teamId`, not player.id. So for GameMode.fourPlayerTeams:
- Player 0: id0, teamId0, arm0 -> teamId0 -> home pieces top-left. Correct (North arm top-left yard).
- Player 1: id1, teamId1, arm1 -> top-right. Correct (East arm top-right).
- Player 2: id2, teamId0, arm2 -> teamId0 -> home pieces top-left. But Player 2's actual arm is South (bottom-right) because armIndex=2. So wrong. Its start gate is (9,7) South, outer tip (14,7). Yet its home pieces drawn in North yard. In traditional 2v2 partners North-South, if team red occupies North yard and South yard? Hard. In standard board, South yard is green. If team0 colors red, maybe both North and South yards should be red? Not possible with current drawing. If they insist team0 uses North yard only, then player2's pieces should travel from North gate? But engine uses armIndex2 South for movement. So visual home position mismatch with actual path. This is a serious UI/engine integration bug: pieces appear in wrong yard and highlight wrong yard. They also start moves from wrong yard when deployed? Deployment path moves from null to fullPath[0] South gate (9,7); UI moving piece from homePieceOffset (top-left) to South gate will animate diagonally across board? In `_drawPieces`, if moving from home, they create startOffset using `homePieceOffset(boardRect, player.teamId, piece.id)` (top-left for team0). If deploying player2, trajectory starts top-left, waypoint South gate (9,7), piece jumps diagonally across center. That is wrong if intended home yard. So significant.

Also `_drawPlayerYards` activeTeamId uses currentPlayer.teamId %4. For player2 team0, highlights top-left yard, not South. So current player's actual yard not highlighted, but team's yard highlighted. Authentic UI should highlight current player's own seat (South). This is a bug.

Potential fix: pass `player.armIndex` (or player.id for non-team) for homePieceOffset, not teamId. Active yard highlight should use `currentPlayer.armIndex` maybe. Team colors should be based on actual seat/team? Hmm team colors maybe teamId; for team mode, South seat could be team red? But visual position should remain armIndex. So pass armIndex for yard positions, and separately use team color. But homePieceOffset only takes a number and uses it as position/color? It only takes playerId param; it doesn't color. Actually homePieceOffset uses teamId to position and also no color? It only positions. So pass `player.armIndex` for correct seat. For active highlight, pass `game.currentPlayer.armIndex`. The yard color could be teamId maybe but position by armIndex. This is a UI bug.

Potential bug in `DaayakattaiBoardGeometry.teamColor`: It maps teamId%4 to colors. In team modes, team 0 red, team1 blue, etc. But seat colors fixed. Good.

Now `finishedRankings` and `_checkWinner` bug in individual modes. Let's formalize:
- GameMode.fourPlayer (individual): teamId = player id (0..3). `_checkWinner` scans teamIds. After player 0 finishes, teamPlayers [0].allFinished true -> returns teamId 0. Immediate game over. It never reaches activePlayers<=1 fallback. Therefore no complete 1st/2nd/3rd rankings. If game should allow all players to finish for rankings, critical.
- GameMode.threePlayer: same.
- GameMode.twoPlayer: activePlayers<=1 triggers before team loop? For player0 finishes, activePlayers length 1 -> fallback adds if active first? Actually activePlayers = players where !allFinished. If player0 finished, activePlayers length1 (player1), fallback adds player1 to ranking, returns finishedRankings.first.teamId =0. So it ranks [0,1]. Game over. If intended game over at first finish, okay. If rankings, okay.
- In fourPlayerTeams: team loop first? Let's simulate: player0 allFinished. activePlayers length 3. team loop: team0 players [0,2] not all (player2 not finished) => no; team1 [1,3] not all. no winner. Continue. When player2 allFinished, team0 all -> returns team0. Good. So teams correct.

Thus `_checkWinner` behaves differently for individual vs team. Need flag: Multi-stage rankings limited by immediate first-finisher win in individual modes. If spec says "Multi-stage rankings: Does it correctly award 1st, 2nd, 3rd, and 4th place?" then FAIL for fourPlayer and threePlayer.

Potential bug: In `_checkWinner` `activePlayers.length <=1` fallback returns `finishedRankings.isNotEmpty ? _players[finishedRankings.first].teamId : 0;`. In team mode, if all but one player finished (e.g., due to both teams nearly done), it adds last active to rankings and then returns first finisher's team. But if the first finisher's team is not the winner? Wait if all but one finished, only one team can have all finished? Let's test 2v2: Team A players0,2 finished; Team B player1 finished, player3 active. activePlayers length1 (player3). The fallback adds player3 to ranking, then returns `_players[finishedRankings.first].teamId`. `finishedRankings.first` is player0 (team0). So it returns team0, which is correct because Team A all finished. But team loop would have already caught team0 all finished when player2 finished, before player1? Unless player1 finished later? Actually when player2 finished, team0 all -> winner team0, game over. So fallback not reached. If team A not all finished, activePlayers length wouldn't be <=1 because two team A? 2v2 all but one active means either team A all finished or team B all finished; winner caught by team loop. So fallback redundant.

But in large team modes, if one team all finished, team loop catches. Fine.

Potential bug in `_checkWinner` for `twoPlayer` / `threePlayer`: team loop maybe makes first. But mode maybe okay.

Now next: "Does a player require 1 (Dhayam) to open the game for their first piece?" Code allows deploy on rollValue ==1 or5. So require 1 or5 for first piece. Does it require 1 specifically? If authentic only 1, then misalignment. The checklist says "Home pieces deploy on 1 (Dhayam) or 5 (Vaigal) to the start gate." Then later "Does a player require 1 (Dhayam) to open the game for their first piece?" Maybe answer: According to code, no, 5 also opens. If authentic first piece maybe must be 1, then bug. Need decide. Could flag as potential minor. But many rules allow 1 or 5 to enter any coin. So likely okay.

CasualDeployMode: setCasualDeployMode enabled => any roll can deploy. This is optional and cleanly separated via `canDeploy = rollValue ==1 || rollValue ==5 || casualDeployMode`. It only affects legal moves; applyMove still uses consumed roll value. Good.

Potential bug: `casualDeployMode` is public mutable; not serialized. Not issue.

Now "Exact roll needed to land on step 66 to reach Pazham?" Code requires targetStep==66 exactly; overshoot not legal. In `_legalMovesForPiece` if targetStep <=66, move; else none. Good. So exact roll needed. But check if on step65 and roll1 target66; can finish. On step64 and roll2. Good.

Potential bug: For pieces at home and deploy with roll 1 or5, targetIndex=0. In `applyMove`, `MoveKind.deploy`: piece._deploy() sets state outer, pathStep=0. It does not capture any opponents at start gate because board is malai. Good. But if there are 4 own pieces at start gate? allowed. Good.

Potential bug: If deploy target gate is occupied by opponent? Start gate is malai, safe, so no capture. Good.

Potential bug: Player.hasVettu only set on cut of opponent pieces on non-malai. What if a player cuts an opponent piece on a regular cell that is occupied by two opponent team pieces? Not possible to land due _canLandOn, but if debug maybe. Fine.

Now need maybe analyze "Vettu lock" more. The code comment in `_legalMovesForPiece`:
```
// Vettu check when approaching/reaching arm tip on return leg:
if (piece.pathStep <= 61 && targetStep > 61) {
  if (player.hasVettu) { ... } else { loop outer }
}
```
But what if piece.pathStep == 61 and targetStep >61, no vettu -> loops. Good.
What if piece.pathStep <61 but targetStep >61, no vettu -> loops. Good.
But the no-vettu loop formula `loopStep = 5 + outerOffset` where `outerOffset = (targetStep - 5) % 56`. Let's verify for various start pathStep. `targetStep = piece.pathStep + roll`. For a no-vettu piece that crosses from outer to gate, we need compute actual path index after move as if it continued on outer without entering inner. The path's outer segment occupies indices 5..61? Actually index5 tip, indices6..61 outer. Continuing another loop, after index61 (tip) should go to index6, index7... The formula `5 + ((targetStep - 5) % 56)` maps target steps to path indices after wrapping at index61. Let's test:
- start pathStep 55, roll 10 => targetStep65. Without vettu, should move from index55 to index60 (target path 55..60?), then at 61 tip, then continue outer indices 6..? Actual movement 10: steps 56,57,58,59,60,61,6,7,8,9? Need path index progression for outer is 55->56->57->58->59->60->61->6->7->8->9? But wait path index 61 is tip; index6 is outerTrack tip+1. So sequence after 61 is 6,7,8... So after 10 steps from 55: step1=56,2=57,3=58,4=59,5=60,6=61,7=6,8=7,9=8,10=9. So target path index =9. Formula: targetStep=65, outerOffset=(65-5)%56 =60%56=4, loopStep=5+4=9. Correct. Good.
- start pathStep 61, roll 6 -> targetStep67, outerOffset=(62)%56=6, loopStep=11. Movement: from 61 step1=6,2=7,3=8,4=9,5=10,6=11. Correct.
So formula good.

But `getMovePath` no-vettu branch for `endStep > startStep`? For start 55, target step=9 (endStep<start), it enters else and computes correct. For start 40 roll 10 target=50 (endStep>start), but no-vettu not triggered because targetStep=50 not >61. It uses else if targetStep<=66 direct. Fine.

Potential bug: In `_advanceTo`, if step >=61 state becomes inner. For no-vettu loop, `targetIndex = loopStep` could be <61, so state remains outer. Good.

Potential bug: `MoveKind.enterInner` is defined but never emitted in `_legalMovesForPiece`? It emits:
```
kind: targetStep == 66 ? MoveKind.finish : MoveKind.innerMove,
...
kind: MoveKind.outerMove ...
```
`MoveKind.enterInner` never used. In applyMove, handles it but never generated. Minor dead code.

Potential bug: `MoveKind.deploy`, `outerMove`, `innerMove`, `finish`; `enterInner` unused.

Potential bug: `Piece.innerIndex` getter could return 5 when finished at step66? Actually if finished state, innerIndex = 5? But getter no state check. `finished` coordinate end gate maybe UI uses innerIndex? Not sure.

Potential bug: `Player.hasVettu` set after capture, but if a player already has vettu, no issue. However in many rules, vettu might need to be earned by each piece before entering; code not.

Now "safe cells (Malai)" count. Code malaiCells includes:
- 4 gates: (5,7),(7,9),(9,7),(7,5)
- 4 corner junctions: (5,5),(5,9),(9,9),(9,5)
- 4 tips: (0,7),(7,14),(14,7),(7,0)
- center house: (6,6),(6,8),(7,7),(8,6),(8,8)
That's 17? Let's count: 4+4+4+5=17. Comment says "4 inner gates + 4 corner junctions + 4 arm tips + center house (5 cells)" Total 17. Earlier comment "all 16 Malai cells (4 gates, 4 junctions, 4 arm tips, 4+1 center cells)" Wait checklist says (4+1 center cells) maybe 4? Actually "4+1 center cells" maybe 5. Board comment says "center house" 5. There are 17 distinct. But typical Malai safe squares: 4 gates + 4 junctions + 4 tips + 1 center? Hmm center 3x3 might be one "home" square, not five. Code treats as 5; but path never enters. Could be okay.

Now need review actual "traditional Tamil Daayakattai" maybe has 8 special squares, not 16? The code has 12 outer safe crosses? It has 4 gates, 4 junctions, 4 tips, center house. Many boards have 16 "Malai" safe cells: the 4 start gates, 4 arm tips, 4 corners, 4 junctions? Actually arm tips are also junctions? Let's not.

Potential misalignment: `malaiCells` includes center house cells as safe but no path; okay.

Now "capture: Does landing on an enemy piece on a non-safe cell send it home?" applyMove loops over other players and pieces with coordinate == landingCoord, non-home/finished, and !Board.isMalai. It sends home. Good.
But what if landing on a regular cell with two enemies from different teams? Since canLand prevents if opponentPiecesCount>=2. Fine.

Potential bug: It doesn't send enemy home if landing on malai, even if enemy there. Safe.

Potential bug: It doesn't grant cut for capturing a single enemy on a regular cell if enemy piece is on the same cell as a teammate? Not possible.

Now "Does a cut grant extra roll immediately?" applyMove sets `extraRollGranted = cutPieces.isNotEmpty` and `_rollingPhase = true`. But note if there are pending rolls after consuming one, extraRollGranted true but turn hasn't ended; user can still make pending moves; after consuming all pending, extraRollGranted true would still keep turn? Wait turnEnded = _pendingRolls.isEmpty && !extraRollGranted. If extraRollGranted true, turnEnded false even when pending rolls empty. Then _rollingPhase = true. User must roll. Good. So extra roll granted. Good.

But "immediately"? It doesn't automatically roll; sets phase true. Good.

Potential bug: If a cut occurs on a move with extraRollGranted true, and there were other pending rolls, after moving all pending, the player still gets to roll. The extra roll grant is not consumed until they roll. Fine.

Now "does a cut set player.hasVettu = true?" Only if `cutPieces.isNotEmpty` after checking non-malai. Yes.

Now need inspect "roll banking" more: The engine's `applyMove` consumes a pending roll by value. It doesn't enforce that moves are made in roll order. Multiple pending rolls with same value; consumedRollValue selects one. This is flexible. Authentic? Many games allow using any rolls in any order; okay.

Potential bug: `getLegalMoves` gets distinct values from pending rolls and returns moves for each value. It does not model using multiple rolls in sequence to move same piece twice? But UI likely applies one move per roll. Fine.

Potential bug: `_legalMovesForPiece` for a piece in home when rollValue matches but target gate occupied by opponent? Start gate is malai so always canLand true, so legal. Even if all four start gates occupied by enemies, safe. Fine.

Now need consider "deploy on 1 or 5" with `_canLandOn` always true for start gate, so no limit on number of pieces at start. Fine.

But "Does a player require 1 (Dhayam) to open the game for their first piece?" If all pieces home and roll 5, code allows deploy. If authentic only 1 for first piece, bug. Need note as possible: The code uses 5 as entry for any piece, including first. If authentic requires first entry only on 1, misalign. But many sources say 1 or 5. We'll note as "minor/verify".

Now potential bug in `DiceRoll._computeValue`: 0+0=12, 0+1=1. In traditional Daayakattai, 0+0 is "12" (sometimes called "Pazham"?) but grants extra. Fine.
But `grantsExtra` includes 12. Is 12 granting extra authentic? Yes many.

Now three-strike forfeit rule: `rollDice` increments `_consecutiveBonusCount` when any bonus. If third, clears pending. But what if player already has legal moves pending from previous rolls? If third bonus rolled, clearing pending means those legal moves are lost. Is that authentic? In some variants, if you roll three consecutive bonus, you lose the turn, including all rolled moves. That may be acceptable. But code doesn't emit a TurnResult with forfeit, but UI can maybe detect wasLastRollForfeited.

Potential bug: `_wasLastRollForfeited` is set in rollDice only when third consecutive bonus. It is not reset elsewhere? It's reset in rollDice at top to false. Good. But after a normal roll or applyMove, it remains previous? Actually rollDice resets each roll; so after third forfeit true, then next turn when rollDice called resets false. Fine.

Potential bug: `rollDice` after third forfeit calls `_advanceToNextPlayer()`; inside `_advanceToNextPlayer` resets `_consecutiveBonusCount=0`, `_rollingPhase=true`. Good.

Potential bug: `skipCurrentRoll` removes one pending roll; if pendingRolls becomes empty and turnEnded, advances. It doesn't reset `_consecutiveBonusCount` there? `_advanceToNextPlayer` resets. Good.

Now "Turn transition UI" not provided; can't fully audit. But can infer from engine. Need categorize: Board painter uses game.currentPlayer index and piece states, likely okay except home yard.

Need produce final report with required format. Need be detailed. We can include code references line numbers maybe not exact line numbers but class/method.

Need include "Production Readiness Grade" maybe FAIL due critical bugs: Jodu, home yard UI, individual rankings. Need use PASS/FAIL/WARN.

Need "Scorecard Table across all 7 Rule Dimensions" maybe with status: Geometry PASS, Dice WARN/PASS, Deployment PASS, Jodu FAIL, Vettu WARN, Win/Rankings FAIL for individual, Integration FAIL.

Need "Deep-Dive Analysis for each Rule Dimension with Code References".

Need "Specific Bugs & Misalignments Identified (with Severity: Critical / Major / Minor)".

Need "Actionable Implementation Plan & Recommended Code Fixes".

Need be precise.

Let's think further: Is Jodu bug critical? In engine, `_canLandOn` returning false for any teammate on regular cell prevents not only pair forming but also normal movement through/onto occupied teammate? It prevents landing on a cell if teammate is there. This is correct if stacking not allowed. But authentic Jodu is central; so Major/Critical. Maybe Critical because renders pair defense impossible. It also conflicts with declared support "Jodu". I'd mark Critical.

The UI home yard bug is Major (or Critical if visual/gameplay mismatch). For team modes, pieces appear in wrong yard. Need mark Major/Critical? It affects all team modes, which is default mode? Default `GameMode.fourPlayerTeams`. In default game, player 2's pieces are drawn in North yard but start from South gate. That means player 2 sees pieces in wrong quadrant, and deployment animation from top-left to South gate? Actually deployment lands at South gate, so piece appears at top-left then jumps to South gate. This is severe. Mark Critical? It doesn't affect engine legality but breaks player comprehension. I'd mark Major or Critical. Given default mode, Major.

Individual rankings bug: If fourPlayer individual, game ends at first finisher, so no 2nd/3rd/4th. If app UI expects rankings, Major. Could be Critical if rankings required. Mark Major.

Now potential bug with team yard highlight and team color mapping. Need explain: `_drawPlayerYards` active yard uses teamId for position; should use currentPlayer.armIndex/seat. The same for `homePieceOffset` passed player.teamId instead of player.armIndex. In team modes with partners on opposite arms, home pieces all show in first teammate's yard. Mark Major.

Now code fixes: Provide explicit `_canLandOn` change to allow friendly singleton and block only if `teammatePiecesCount >= 2` (or pair limit). But need consider friend on regular with two already. We can recommend:
```
if (teammatePiecesCount >= 2) return false; // max pair size
if (opponentPiecesCount >= 2) return false;
if (opponentPiecesCount == 1 && teammatePiecesCount > 0) return false? // Hmm if cell has one teammate and one opponent, should a second friendly be allowed? If yes, it can land and cut the opponent. This is likely desirable. So allow.
```
But consider if cell has one teammate and one opponent (mixed) and same player's third piece tries landing? It would see teammatePiecesCount=1, opponentPiecesCount=1: allow. applyMove will cut opponent; then two friendly. Good.
But if first friendly is already on a cell with opponent? Can that happen? Under old code no; under new code maybe if friendly landed on opponent, it would cut, so no opponent. But if by debugging, fine.

Also need maybe adjust `applyMove` capture: currently on landing it cuts all opponents at landingCoord. If landingCoord has a friendly piece? Good. If landingCoord has two opponents? Not allowed.

Could also implement pair movement? If authentic pair moves together, not implemented. We can note as future enhancement.

Fix `_checkWinner`: For individual modes, do not treat unique teamId as team; either:
- Add `bool isTeamMode` based on mode; only run team loop when mode in team modes.
- Or after first finisher in individual, keep game going for rankings; but if winningTeamId should be first finisher, return winner only after all others finished or maybe separate `firstFinished` flag. Better: in individual modes, winner is first to finish; rankings can be recorded for all by allowing game continue, but game over? Usually game over means winner determined. For rankings, the game could continue after winner. But engine's `isGameOver` would stop moves. Could instead have separate `winningPlayerId` and keep game? Not current design. Simpler: correct `_checkWinner` to only run team loop for team modes; in individual, use activePlayers<=1 fallback? Wait if individual with 4 players, when first player finishes, activePlayers length3; you'd not declare winner until all but one? That would be wrong if winner is first finisher. Need know desired. The code's "finishedRankings" comment suggests game continues until all finish, awarding first as winner but allow rankings. But engine has one `_winningTeamId` and `isGameOver`. Could be redesigned.

Maybe they intended individual mode to be first player wins; then `_checkWinner` team loop returns first. But if they want rankings, need separate. We'll recommend: For individual mode, set winner first player to finish but keep ranking list; either freeze win and allow sandbox? Hmm. If game must stop at winner, rankings beyond winner won't be computed. The checklist specifically asks multi-stage rankings, so code fails. We can propose either (a) if only winner needed, remove ranking claim; (b) if rankings needed, introduce a ranking phase and don't set `_winningTeamId` as gameOver until all players finish, while preserving `winnerTeamId` separately. But that is larger.

Maybe `_checkWinner` fallback activePlayers <=1 actually handles individual if team loop doesn't return prematurely? Wait for individual, if first finisher doesn't return in team loop and instead only fallback when all but one finished, then it would rank all and declare first finisher at the end. But the game over would occur when second-last finishes? Actually when activePlayers length 1, it adds last active and returns first finisher. That would mean game doesn't end when first player finishes, but when all but one finish, which is not typical. But if goal is multi-stage rankings, this is okay. However current team loop short-circuits. So fix could simply: only run team loop if mode is team-based. Then individual mode winner at activePlayers<=1, not first finisher. But that would mean the last player's completion determines when game over, not first. Is that intended? In a ranking scheme, yes often game ends when all places determined. But many games end when first player finishes. The original code's team loop for individual gives first-finisher winner immediate. Which is more likely? The existence of `finishedRankings` suggests ranking but not conclusive.

Let's see `_checkWinner` fallback activePlayers<=1 adds the last active player to finishedRankings before returning winner first finisher. So it seems they intended game to continue until all players finish and rank 1st..last. But the team loop breaks that for individual. So likely bug. Yes, they wanted multi-stage rankings; the team loop should only apply to team modes. So mark Major/Critical for individual modes: game over prematurely and rank list incomplete.

Need include `GameMode.fourPlayerTeams` default team mode works; two/three/fourPlayer individual broken for rankings.

Potential bug: `GameMode.twoPlayer` if player0 finishes, activePlayers length1 fallback adds player1 and returns player0. So twoPlayer rankings okay? It ranks all two and game over. But if one player finishes, game over; okay. For three/four, same issue.

Now other bugs.

Let's examine `_advanceToNextPlayer`:
```
do {
 _currentPlayerIndex = (_currentPlayerIndex + 1) % _players.length;
} while (_players[_currentPlayerIndex].allFinished && !isGameOver);
```
If all players finished? `_winningTeamId` set earlier, game over; probably not called. But if all players finished (e.g., debug), loop infinite? Could be. Not relevant.

Potential bug: `rollDice` if game over etc. Good.

Potential bug: `DiceRoll grantsExtra` based on value. In `rollDice`, after non-bonus roll, `_consecutiveBonusCount=0`. But if player rolled bonus, then non-bonus, then later uses pending bonus? Not relevant. The "three consecutive bonus" counts only rolls in current rolling phase. It resets on non-bonus. Good.

Potential bug: `_consecutiveBonusCount` resets on any non-bonus roll, but after making a move and rolling extra (capture), it's a new rolling phase; count resets in applyMove. Good.

Potential bug: After a cut extraRollGranted, `_consecutiveBonusCount=0`; but if they then roll a bonus, count increments. Fine.

Potential bug: `skipCurrentRoll` when there are multiple pending rolls and skip one. It doesn't reset `_consecutiveBonusCount` or `_rollingPhase`. If player skips a bonus roll, _pendingRolls may still have others; needsRoll remains whatever it was? `_rollingPhase` not changed. If they skipped all but one and then no non-bonus? Hmm `skipCurrentRoll` could be used to forfeit one roll. If pending becomes empty, end. Fine. Not major.

Potential bug: `skipCurrentRoll` doesn't clear all pending when forfeit? It only removes one. Could be used to skip each. Not relevant.

Need maybe evaluate "Vettu (cut) sends home" and "a cut grants extra roll" conflicts with bonus roll. The code has extraRollGranted on cut; but some rule variants may not. We can note as aligns with common "cut gives another roll" but verify.

Now "Pawn deployment: Does a player require 1 to open game for their first piece?" As above.

Potential bug: `hasVettu` is set for any cut even if the player already finished? Not possible because finished players skipped in current. But if a player's piece cuts on last move and then allFinished, hasVettu true but game over. Fine.

Potential bug: `_canLandOn` includes safe check first; if Board.isMalai returns true, it doesn't call `_canLandOn`? It returns true. So safe cells always landable even if four opponents. Good.

Potential bug: Capture is not performed after landing on safe cells; so if a piece lands on safe cell with opponents, no cut. Correct.

Potential bug: Does moving through an opponent's piece cut it? Not implemented. Authentic? Capture usually only on final square, so okay. If authentic cuts on path, not likely.

Potential bug: `MoveKind.enterInner` unused; not issue.

Potential bug: `Board.innerPaths` not used except Player initializes innerPath; maybe UI handles inner move path? Not.

Potential bug: `Board.startOuterIndices = [0,14,28,42]` but playerFullPaths start at inner gates, not outer. Compatibility only.

Potential bug: `Player.innerPath` from Board.innerPaths: lists coordinates from outer near tip inward to gate. For Player 0 innerPaths = [(1,7),(2,7),(3,7),(4,7),(5,7)]. That is return leg. Could be used by UI. Good.

Potential bug: `Player.startOuterIndex = Board.startOuterIndices[armIndex %4]`; for player armIndex works. Good.

Potential bug in `_createPlayers`: `Player make(int id, int teamId, int armIndex) => Player(id, teamId, armIndex, coinsPerPlayer: coinsPerPlayer);` In `GameMode.fourPlayerTeams`:
```
make(0,0,0),
make(1,1,1),
make(2,0,2),
make(3,1,3),
```
Team 0 players arm0 and arm2 (opposite), Team 1 arm1 and arm3 (opposite). Good. That is authentic 2v2 partners opposite.

But UI active yard bug as noted due teamId.

Potential bug in `_drawPlayerYards`: It only draws 4 team yards; for team modes, there are still 4 yards, but opposing partners team colors should maybe both same. The code doesn't. Mark integration.

Potential bug: `homePieceOffset` supports up to 6 coins: row = pieceId ~/2, col = pieceId %2; with 6 pieces, rows 0..2, cols 0..1; okay. But pieceId up to5. Fine.

Potential bug: In `_drawPieces`, for home pieces, it uses `homePieceOffset(boardRect, player.teamId, piece.id)`. This parameter is named playerId? The function signature `homePieceOffset(Rect boardRect, int playerId, int pieceId)`. Passing teamId is semantic bug. Already noted.

Potential bug: In `_drawPieces`, `final key = '${player.id}-${piece.id}';` For players from different teams but same id? IDs unique. Good.

Potential bug: For moving piece from home, `moveFromCell` can be `BoardCoordinate(-1,-1)` maybe sentinel. Not issue.

Potential bug: `getMovePath` for deploy returns path `[player.fullPath[0]]`. For UI, moving from home to fullPath[0] with waypoints maybe 2 points? It might not show hop? Not issue.

Potential bug: `getMovePath` no-vettu path uses `player.fullPath[actual]`. But if actual computed as 5+(step-5)%56; for step maybe >61 but actual could be 5..60. Good. `getMovePath` doesn't include start step; only intermediate and target. For normal forward direct, startStep+1 to endStep. For no-vettu branch, startStep+s may wrap; actual correct.

Potential bug: In `getMovePath`, if endStep == startStep (move rollValue 0? Not possible because roll value never 0 except maybe? No, dice values min 1 or 12. Move never).

Potential bug: `_legalMovesForPiece` for outer/inner with targetStep == 66 finish; kind finish. Does `applyMove` for finish set piece._finish and state finished. Good.

Potential bug: `_advanceTo` if pathStep >=66 sets finished and pathStep=66. Good.

Potential bug: `sendHome` sets state home, _pathStep=0. But pathStep for home should maybe remain? Not issue.

Potential bug: `Piece.coordinate` for finished returns owner.fullPath[66] (start gate). That is same as initial start gate; UI draws finished pieces at start gate. Is that authentic? When a piece reaches pazham/finished, it stays at the start gate? In many games, finished pieces go to center home. In Daayakattai, after reaching the end, piece may enter center house or removed from board? The code chooses end gate = start gate (circle), not center house. Authentic? Let's recall. Board has center "home square" (house). Pieces that finish may go to the center house, not stay at start gate. In Daayakattai, after completing the path, the coin enters the center "Pazham" square? Hmm. In the board layout, the inner start/end gate is near center, and the center 3x3 house is the final home. The code comments "Reaching the starting square (index 66) completes the win (Pazham)." It sets coordinate finished to owner.fullPath[66] (start gate). But traditional board may have pieces finish at center house (the 3x3 center), not the start gate. Need examine code path. The full path ends at start gate. The center house is not part of path, maybe only decorative. In many Daayakattai boards, the center 3x3 (or central square) is the "home" where pieces are safe after winning. They may still be visually there. The code leaves finished pieces at the start gate, which is a safe malai cell, not center. This could be misaligned. Let's investigate.

The code has `malaiCells` includes center house. `_canLandOn` special (7,7). UI draws center home square 3x3. But no path enters it. If finished pieces should go to center house, `Piece.coordinate` should maybe return a center house coordinate or PieceState.finished should be drawn at center. The UI `_drawPieces` for finished:
```
if (piece.state == PieceState.finished) {
  final coord = piece.coordinate ?? player.endGateCoordinate;
  center = DaayakattaiBoardGeometry.cellCenter(boardRect, coord.x, coord.y);
}
```
So finished drawn at endGate coordinate (start gate), not center. Is that authentic? In many traditional Indian games, after completing the circuit, pieces enter the central home. But in Daayakattai perhaps the start/end gates are the final cells and pieces stay there. The code's comment says "Finish: Reaching the starting square (index 66) completes the win (Pazham)." Maybe "Pazham" means fruit/cut token, not final center. Need know.

In Daayakattai, the board has 15x15 with a center cross. The four "malai" gates and center home are safe. The final leg enters through the gate to "Pazham" (finish) maybe at the gate. I think finished pieces are removed from board or placed in center house. The fact UI has center house suggests pieces should be placed there. But code doesn't. Could flag as minor visual/integration ambiguity.

Let's verify path: Player full path index66 = start gate (5,7). That is adjacent to center house (6,6 etc). The center house is not on path. In traditional Daayakattai, the track may end at the gate and piece moves into center house after exact roll. The code's `index66` is gate, and `_finish()` pathStep=66, coordinate gate. So no movement into center. The checklist says "Finish: Reaching the starting square (index 66) completes the win (Pazham)." They explicitly assert this. So in their rule, finish at starting square. But authentic? Could be variant. We can note: center house underused; if authentic rules require final pieces in center house, then misalignment. But not as strong as others.

Now "authentic Tamil Daayakattai" start/end gates are (5,7),(7,9),(9,7),(7,5). Code matches. Good.

Potential issue with board outer track: Does the outer track include start gates? No. Start gates are off outer track. Good.

Now need maybe evaluate turn sequence issue: In `rollDice`, if roll.grantsExtra and `_consecutiveBonusCount == 3` after increment, it calls `_advanceToNextPlayer()` before returning roll. But `_advanceToNextPlayer` increments `_currentPlayerIndex` even if the player had pending rolls? It clears `_pendingRolls`. It sets `_rollingPhase=true`. Good. But `skipCurrentRoll` or `applyMove` not called. Good.

Potential bug: `_consecutiveBonusCount` increments for each bonus roll; if first roll bonus, second roll non-bonus, count reset. The non-bonus roll is added to _pendingRolls. Then `_rollingPhase=false`. Good.

Potential bug: `extraRollGranted` set in `applyMove` after `cutPieces.isNotEmpty`, but `TurnResult.extraRollGranted` returned as cutPieces. Good.

Potential bug: `_extraRollGranted` field may be stale after `rollDice`. rollDice resets false. applyMove sets. fine.

Now perhaps analyze "can a piece move backward?" No code no. Authentic no.

Now "Jodu" pair movement: Not supported because legal moves only single piece. If you have a pair and roll one value, can you move both together? Traditional? In many games, pairs move together? Actually in Daayakattai, a "jodi" (pair) can move as a single unit, and only a pair can cut a pair maybe. If unsupported, another Jodu gap. We'll mention.

Now "enemy can cut a single piece by landing on it": yes. "If landing on a cell with two enemies, blocked": yes but pair creation impossible.

Potential bug: In `_canLandOn`, for normal regular cell with one opponent and no teammate, it returns true. applyMove cuts opponent. Good.

Now "safe cells protected from capture": `applyMove` skips capture if landing coord is malai. But what about if landing on safe cell and moving from there? It's safe only on landing, no capture. Good.

Now "Manhattan distance=1 for all consecutive steps": verified.

Let's maybe construct formal proof:
- OuterTrack length 56, wrap diff (0,7) to (1,8) etc. We can mention all consecutive pairs verified.
- Player full paths: outward legs indices 1..5 monotonic Manhattan 1; outer loop inherits; return legs monotonic.
- No diagonal: confirmed.

Need maybe include scorecard table with statuses:
1. Board Geometry & Trajectory: PASS (minor center-house note)
2. Dice Mechanics & Bonus Turns: PASS with caveat (three-strike mixed bonus)
3. Pawn Deployment: PASS (or WARN if 1/5 opening)
4. Jodu: FAIL (critical)
5. Vettu & Inner Track: WARN (player-level vettu not consumed; otherwise pass)
6. Pazham & Rankings: FAIL (individual ranking broken)
7. Engine vs UI Integration: FAIL (home yards wrong in team modes)

Need maybe include additional dimension "Game Modes" extension with 6/8/12 team issues. Could include under integration.

Need produce "Deep-Dive Analysis" with code references:
- Board geometry: `outerTrack`, `startGates`, `armTips`, `_generatePlayerPath`, `malaiCells`.
- Dice: `DiceRoll._computeValue`, `grantsExtra`, `rollDice` three-strike, `_pendingRolls`.
- Deployment: `_legalMovesForPiece` home case, `casualDeployMode`.
- Jodu: `_canLandOn`, `applyMove` capture.
- Vettu: `_legalMovesForPiece` vettu check, `applyMove` hasVettu, `MoveKind.enterInner` unused.
- Win/rankings