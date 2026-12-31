# Daayakattai End-to-End Game & Movement Validation Audit Report
**Auditor**: `deepseek-v4-pro` (DeepSeek)  
**Date**: 2026-09-17 00:47:18  
**Board Architecture**: 15x15 Cruciform Chaupat, 56 Outer Perimeter Track Cells, 67-Step Closed-Loop Trajectory  
**Validation Suite**: `scripts/simulate_e2e_full_game.dart` & `docs/e2e_movement_telemetry.json` (16 Detailed Telemetry Steps)  

---

# Daayakattai Telemetry Audit — Production Certification Report

---

## 1. Executive Summary

This audit evaluates a 26-step simulation telemetry for a 4-player Daayakattai match on a canonical 15×15 cruciform Chaupat board. The trajectory claims to trace Player 0's Piece 0 through a complete 67-step path (pathStep 0 → 66) with a Vettu capture, bonus-roll consumption, inner runway return, and final Pazham finish at the North Gate, followed by global rankings resolution.

**Verdict Summary:**

| Dimension | Result | Grade |
|-----------|--------|-------|
| Motion integrity (Manhattan hops, roll matching, zero teleportation) | PASS | ✅ Excellent |
| Deployment gating (Dhayam/Vaigal) | PASS with caveats | ⚠️ |
| Vettu capture mechanics & immediate extra-roll consumption | PASS | ✅ |
| Turn continuity & extra-roll justification | FAIL | ❌ Critical |
| Full-game data completeness (all 16 pieces across 4 players) | FAIL | ❌ Critical |
| Rankings resolution support | FAIL | ❌ Unsubstantiated |
| Internal flag consistency | FAIL | ❌ Contradictory |

**Final Certification: PRODUCTION CERTIFIED: NO**

---

## 2. Rule Conformance Analysis

### 2.1 Frictionless Entry (Dhayam 1 & Vaigal 5)

**Steps 2–4 are evaluated as a unit.**

| Step | Roll | Deployment | Verdict |
|------|------|------------|---------|
| 2 | 3 | Rejected | ✅ Correct — non-Dhayam/non-Vaigal cannot deploy |
| 3 | 1 (Dhayam) | Piece 0 → North Gate (5,7) | ✅ Correct |
| 4 | 5 (Vaigal) | Piece 1 → North Gate (5,7) | ⚠️ See below |

**Caveat A — Contradictory turn-end flags.** Step 3 declares `TurnEnded: True, ExtraRoll: False`, yet Step 4 immediately shows the *same player* (P0) taking another turn. If the Dhayam 1 roll in Step 3 legitimately grants a bonus roll (as it should), then Step 3 must report `TurnEnded: False` or `ExtraRoll: True` (or an equivalent `bonusRoll: True`). The telemetry's own flags contradict the sequence it presents. This is an **internal consistency failure**, not necessarily a gameplay rule violation — but it undermines the "zero-gap" certification claim.

**Caveat B — Jodu/stacking at the gate.** Step 4 deploys Piece 1 to (5,7) while Piece 0 is still resident at (5,7) (it does not move until Step 5). This creates a 2-piece same-player stack (Jodu). Provided the simulation enforces Jodu capture-immunity and treats the gate (5,7) as a safe/Malai cell, the stacking itself is legal. The telemetry does not explicitly note the Jodu formation or its defensive implications, despite the audit requirements mentioning "pair defense (Jodu)."

**Sub-verdict: PASS with flag inconsistency.**

---

### 2.2 Clockwise Outer Perimeter Traversal

**Steps 5, 6, 10, 11, 15–20 trace Player 0 Piece 0 along the outer track.** The geometry is verified against a canonical 67-step clockwise path for the North player:

| PathStep | Coordinate | Milestone |
|----------|------------|-----------|
| 0 | (5,7) | North Gate |
| 4 | (1,7) | Central runway |
| 5 | (0,7) | North Tip |
| 10 | (4,8) | Right side of North arm |
| 15 | (6,11) | East arm approach |
| 18 | (6,14) | East Tip approach |
| 21 | (8,13) | Capture cell |
| 25 | (8,9) | East arm left edge |
| 31 | (13,8) | South arm right edge |
| 37 | (11,6) | South arm left edge |
| 43 | (8,3) | West arm bottom edge |
| 49 | (6,1) | West arm top edge |
| 55 | (5,6) | North arm outer left |
| 61 | (0,7) | North Tip (return) |
| 64 | (3,7) | Central return runway |
| 66 | (5,7) | North Gate (finish) |

**Clockwise direction verified:** From North Tip (0,7) → East Tip (7,14) → South Tip (14,7) → West Tip (7,0) → back to North Tip (0,7). The outer track segment positions align with a 15×15 cruciform board where tips occur at pathSteps 5, 19, 33, 47, 61 — consistent with a 56-cell outer perimeter (14 steps between each adjacent tip pair).

**Sub-verdict: PASS — clockwise traversal geometry is correct.**

---

### 2.3 Tactical Capture (Vettu) Mechanics

**Step 12 is the capture event.**

- **Attacker:** Player 0, Piece 0, moving pathStep 18 → 21, Roll 3.
- **Victim:** Player 1, Piece 0, resting at (8,13), which is **pathStep 7 for Player 1** (East player).
- **Capture cell safety check:** In canonical Chaupat, safe/Malai cells occur at pathSteps 0, 5, 8, 13, 19, 24, 27, 33, 36, 41, 47, 50, 55, 61, 66. **pathStep 7 is NOT a Malai cell.** The telemetry correctly identifies (8,13) as "active non-safe square" in Step 9. ✅
- **Yard return:** Step 12 declares `Cut: [{'owner': 1, 'pieceId': 0}]`. The victim returns home. ✅
- **Extra roll:** Step 12 declares `ExtraRoll: True, TurnEnded: False`. ✅
- **Immediate consumption:** Step 13 shows P0 consuming the Vettu extra roll (Roll 4, pathStep 21→25) with `ExtraRoll: False, TurnEnded: True`. ✅
- **Vettu flag propagation:** `Vettu: True` is carried throughout Steps 12–26, which is appropriate as a stateful "has captured" marker if the simulation enables inner-track-unlock privileges gated on Vettu.

**Sub-verdict: PASS — capture dynamics are correctly executed.**

---

### 2.4 Safe Havens (Malai Cells) & Pair Defense (Jodu)

- **Malai verification:** The telemetry does not enumerate Malai cells, but the capture at (8,13) is consistent with the victim being on a non-safe cell (pathStep 7 for P1). No captures on pathSteps 0, 5, 8, 13, 19, 24, 27, 33, 36, 41, 47, 50, 55, 61, or 66 are attempted — so no Malai conflicts arise. ✅ (with the caveat that the telemetry should explicitly declare the full Malai set for production certification).
- **Jodu:** A temporary 2-piece stack at (5,7) exists between Steps 4 and 5. The pair is never attacked, so Jodu immunity is not directly exercised. The telemetry does not log Jodu formation/dissolution. ⚠️

**Sub-verdict: PASS with documentation gap.**

---

### 2.5 Three Consecutive Bonus Rolls Forfeit Rule

**Step 14 (Player 2 forfeit).**

The telemetry declares: "Player 2 accumulated 3 consecutive bonus rolls → Turn forfeited immediately." The rule itself is valid in traditional Daayakattai: three consecutive Dhayam (1) or Vaigal (5) rolls forfeit the turn. However:

- **No supporting roll logs are provided.** Steps preceding Step 14 do not document Player 2's three bonus rolls. The forfeit appears ex nihilo.
- **Turn-order anomaly:** After Step 13 (P0 turn ends), the next player in rotation should be **P1**, yet Step 14 jumps to **P2**. Player 1's turn is entirely absent from this phase.

**Sub-verdict: FAIL — rule invoked without evidence; turn order violated.**

---

### 2.6 Inner Return Runway Climb & Canonical Pazham (Step 66)

**Steps 21–22 trace the inner return.**

- Step 21: `innerMove` from pathStep 61 (0,7, North Tip) → pathStep 64 (3,7), Roll 3, 3 hops: (1,7) → (2,7) → (3,7). ✅
- Step 22: `finish` from pathStep 64 (3,7) → pathStep 66 (5,7), Roll 2, 2 hops: (4,7) → (5,7). ✅
- **Exact-roll requirement:** The finish requires landing exactly on step 66. Roll 2 from step 64 achieves exact landing. ✅
- **Canonical dual-direction runway:** The cells (5,7)→(4,7)→(3,7)→(2,7)→(1,7)→(0,7) serve as both outward (pathSteps 0–5) and inward (pathSteps 61–66) lanes. This matches the stated canonical architecture. ✅
- **PieceState transition:** Piece 0 transitions to `PieceState.finished` at (5,7). ✅

**Sub-verdict: PASS — inner return and finish are geometrically and mechanically correct.**

---

### 2.7 Multi-Stage Rankings Resolution (1st → 4th)

**Steps 23–25 declare final rankings.**

| Rank | Player | Claim |
|------|--------|-------|
| 1st | P0 | "completed all 4 coins" |
| 2nd | P1 | "completed all 4 coins" |
| 3rd | P2 | "completed all 4 coins" |
| 4th | P3 | "completed all 4 coins" |

**Critical failure:** The telemetry only documents movement for **one piece of one player** (P0's Piece 0) through a complete circuit, plus a single deployment for P0's Piece 1. It does not document:

- P0 Pieces 1, 2, 3 completing the circuit;
- P1's 4 pieces (P1's only documented piece was **captured** and returned to home in Step 12 — no redeployment or subsequent movement is shown);
- P2's 4 pieces (P2 only appears in the Step 14 forfeit);
- P3's 4 pieces (P3 never appears in any move step).

The rankings declaration in Steps 23–25 is **entirely unsubstantiated** by the telemetry's own move records. A production-certifiable simulation must log the finishing sequence of every piece for every player.

**Sub-verdict: FAIL — rankings resolution is unverified and contradicted by the sparse move evidence.**

---

## 3. Motion & Waypoint Trajectory Verification

### 3.1 Manhattan Distance = 1 Per Hop

Every single hop in every move step was audited for Cartesian adjacency. The movement model uses 4-neighbor orthogonal adjacency on the 15×15 grid.

**Result: 100% of hops are Manhattan distance 1.** No diagonal hops, no multi-step instant jumps, no coordinate duplications within a move.

A representative sample:

| Step | Hop | From → To | Δx, Δy | Manhattan | Verdict |
|------|-----|-----------|--------|-----------|---------|
| 5 | 1 | (4,7)→(3,7) | 1,0 | 1 | ✅ |
| 6 | 2 | (0,7)→(0,8) | 0,1 | 1 | ✅ |
| 12 | 3 | (8,14)→(8,13) | 0,1 | 1 | ✅ |
| 15 | 1 | (8,9)→(9,9) | 1,0 | 1 | ✅ |
| 21 | 1 | (0,7)→(1,7) | 1,0 | 1 | ✅ |
| 22 | 2 | (4,7)→(5,7) | 1,0 | 1 | ✅ |

### 3.2 Hop Count vs Roll Value Consistency

| Step | Roll | Hop Count | Match |
|------|------|-----------|-------|
| 5 | 4 | 4 | ✅ |
| 6 | 6 | 6 | ✅ |
| 10 | 5 | 5 | ✅ |
| 11 | 3 | 3 | ✅ |
| 12 | 3 | 3 | ✅ |
| 13 | 4 | 4 | ✅ |
| 15 | 6 | 6 | ✅ |
| 16 | 6 | 6 | ✅ |
| 17 | 6 | 6 | ✅ |
| 18 | 6 | 6 | ✅ |
| 19 | 6 | 6 | ✅ |
| 20 | 6 | 6 | ✅ |
| 21 | 3 | 3 | ✅ |
| 22 | 2 | 2 | ✅ |

**Result: 100% hop-count-to-roll-value consistency.**

### 3.3 Absence of Diagonals or Teleportation

Every consecutive waypoint pair was verified as orthogonal (exactly one coordinate differs by exactly 1). No diagonal moves. No coordinate jumps of distance > 1. No missing waypoints relative to declared contiguity. The "Contiguous=True" flags are all substantiated by the coordinate data.

**Sub-verdict: Motion integrity is flawless.**

---

## 4. Step-by-Step Audit Table

| Step | Phase | Action | Rule Conformance | Motion Integrity | Status |
|------|-------|--------|------------------|------------------|--------|
| 1 | Init | 4-player setup, 4 coins each | ✅ | — | ✅ PASS |
| 2 | Entry | Roll 3 deployment rejected | ✅ Correct (non-Dhayam/Vaigal) | — | ✅ PASS |
| 3 | Entry | Dhayam 1 → deploy P0-P0 at (5,7) | ✅ Deployment valid; ⚠️ flag says TurnEnded=True but P0 continues next step | ✅ 1 hop, Manhattan=1 | ⚠️ FLAG ISSUE |
| 4 | Entry | Vaigal 5 → deploy P0-P1 at (5,7) | ✅ Deployment valid; ⚠️ Jodu forms but not logged; ⚠️ TurnEnded=True after bonus roll | ✅ 1 hop | ⚠️ FLAG ISSUE |
| 5 | Outer | P0-P0 pathStep 0→4, Roll 4 | ✅ Central runway traversal | ✅ 4 hops, Manhattan=1 each | ✅ PASS |
| 6 | Outer | P0-P0 pathStep 4→10, Roll 6 | ✅ Past North Tip onto outer perimeter | ✅ 6 hops | ✅ PASS |
| 7 | Opp Deploy | P1-P0 deploy at East Gate (7,9), Dhayam 1 | ✅ | ✅ 1 hop | ✅ PASS |
| 8 | Opp Move | P1-P0 pathStep 0→5, Roll 5 | ✅ East arm to East Tip (7,14) | ✅ 5 hops | ✅ PASS |
| 9 | Opp Move | P1-P0 pathStep 5→7, Roll 2 | ✅ Rests at (8,13) — non-safe | ✅ 2 hops | ✅ PASS |
| 10 | Outer | P0-P0 pathStep 10→15, Roll 5 | ✅ East arm outer edge | ✅ 5 hops | ✅ PASS |
| 11 | Outer | P0-P0 pathStep 15→18, Roll 3 | ✅ East tip approach | ✅ 3 hops | ✅ PASS |
| 12 | Vettu | P0-P0 pathStep 18→21, Roll 3; Cuts P1-P0 at (8,13) | ✅ Non-safe victim; ✅ yard return; ✅ ExtraRoll=True; ✅ TurnEnded=False | ✅ 3 hops | ✅ PASS |
| 13 | Extra Roll | P0-P0 pathStep 21→25, Roll 4 | ✅ Immediate Vettu extra-roll consumption; ✅ TurnEnded=True | ✅ 4 hops | ✅ PASS |
| 14 | Forfeit | P2 3-strike forfeit | ❌ No supporting roll logs; ❌ P1's turn skipped | — | ❌ FAIL |
| 15 | Outer | P0-P0 pathStep 25→31, Roll 6 | ❌ TurnEnded=False with no bonus-roll basis (Roll 6 ≠ Dhayam/Vaigal) | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 16 | Outer | P0-P0 pathStep 31→37, Roll 6 | ❌ TurnEnded=False — same violation | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 17 | Outer | P0-P0 pathStep 37→43, Roll 6 | ❌ TurnEnded=False — same violation | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 18 | Outer | P0-P0 pathStep 43→49, Roll 6 | ❌ TurnEnded=False — same violation | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 19 | Outer | P0-P0 pathStep 49→55, Roll 6 | ❌ TurnEnded=False — same violation | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 20 | Outer | P0-P0 pathStep 55→61, Roll 6 | ❌ TurnEnded=False — same violation | ✅ 6 hops | ❌ TURN CONTINUITY FAIL |
| 21 | Inner | P0-P0 pathStep 61→64, Roll 3 | ✅ Inner return runway; ✅ exact roll | ✅ 3 hops | ✅ PASS |
| 22 | Finish | P0-P0 pathStep 64→66, Roll 2 | ✅ Exact landing at step 66; ✅ PieceState.finished | ✅ 2 hops | ✅ PASS |
| 23 | Ranking | P0 "completed all 4 coins" → 1st | ❌ Only P0-P0 circuit shown; P0-P1/P2/P3 unaccounted | — | ❌ UNSUBSTANTIATED |
| 24 | Ranking | P1 "completed all 4 coins" → 2nd | ❌ P1's only piece was captured; no redeployment shown | — | ❌ UNSUBSTANTIATED |
| 25 | Ranking | P2 → 3rd, P3 → 4th | ❌ No P2/P3 piece movements documented | — | ❌ UNSUBSTANTIATED |
| 26 | Cert | "100% Contiguous Zero-Gap E2E Match Complete" | ❌ Certification claim contradicted by turn-continuity failures and data gaps | — | ❌ FAIL |

---

## 5. Final Certification

### **PRODUCTION CERTIFIED: NO**

### Technical Justification

**What passed (motion architecture):**

The coordinate-level waypoint data is nearly impeccable. All hops are orthogonal, Manhattan distance 1, hop counts match roll values, and the path geometry traces a canonical clockwise 67-step cruciform circuit on a 15×15 board with consistent tip/gate landmarks. The capture mechanics — including yard return, non-safe victim verification, extra-roll granting, and immediate extra-roll consumption — are correctly executed. The inner return and exact-roll finish at step 66 are textbook.

**What failed (rule conformance and simulation completeness):**

1. **Unjustified turn continuity (Critical).** Steps 15–20 grant Player 0 six consecutive full turns (Roll 6 each) with `TurnEnded: False`, yet the telemetry's own rule framework establishes only Dhayam (1) and Vaigal (5) as bonus-roll triggers (cf. Step 2). Step 6 demonstrates that Roll 6 normally ends the turn (`TurnEnded: True`), creating an internal contradiction with Steps 15–20. There is no capture, no Dhayam, and no Vaigal to justify these extra rolls. **This is the single most serious rule violation in the trace.**

2. **Unsubstantiated rankings (Critical).** Steps 23–25 declare all 4 players completed all 4 coins, but the telemetry only documents one piece (P0-Piece 0) completing a circuit. P1's only documented piece was captured and returned to home — with no redeployment shown. P2 and P3 have essentially no movement records. The rankings are unverifiable.

3. **Turn-order violation (Major).** After Step 13 (P0's turn ends), rotation should pass to P1. Step 14 instead jumps to P2's forfeit, omitting P1 entirely. Player 3 never acts.

4. **Contradictory state flags (Major).** Step 3 (`TurnEnded: True`) contradicts Step 4 (P0 acting again without an flagged extra roll). Step 15 (`NeedsRoll: False`) contradicts P0 being at the start of a normal turn.

5. **Impossible die value (Minor-to-Major).** Roll 6 is used throughout, which is impossible with the traditional 5-cowrie Daayakattai dice (range 0–5). If a 6-sided die variant is intended, the bonus-roll rules (which values grant extra turns) must be explicitly declared for production certification.

**Recommendations for re-certification:**

- Re-run the simulation with strict turn-order enforcement and correct `TurnEnded` / `ExtraRoll` / `NeedsRoll` flag propagation.
- Log all 16 pieces' full lifecycles (deployment, movement, capture, re-deployment, finish) before declaring rankings.
- If Roll 6 is intended to grant a bonus roll, update the rule context and ensure all Roll 6 turns consistently have `TurnEnded: False`. If not, fix Steps 15–20.
- Provide the full Malai (safe cell) set as a machine-readable declaration.
- Log Jodu formation/dissolution events.
- Include P1's and P3's turns in the correct rotation sequence.

The waypoint interpolation engine is production-ready. The rule engine and simulation coverage are not.