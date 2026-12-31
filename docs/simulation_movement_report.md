# Daayakattai Simulation Audit Report

**Board:** 15×15 cruciform (Daayakattai / Dayakattai)
**Audit scope:** 7 chronological telemetry steps
**Auditor role:** Game Rules Arbiter & Animation Motion Auditor

---

## Global Reference Model

Before auditing individual steps, the following canonical geometry is asserted as the baseline for verification:

| Element | Canonical Coordinate | Notes |
|---|---|---|
| North Gate (deploy) | (5, 7) | outerIndex 13 |
| South Gate (deploy) | (9, 7) | outerIndex 41 |
| Center Home (Pazham) | (7, 7) | sacred center |
| East arm outer cells | (6, y) column | y decreasing toward corner |
| Inner path arm | (x, 7) row | x increasing toward center |

**Critical observation:** The telemetry contains a systematic and severe mismatch between the **stated cell coordinates** in the narrative/notes and the **actual waypoint coordinates** emitted by the engine. This is the central finding of this audit.

---

## Step 1 — Deployment (Dhayam 1), Player 0, Piece 0

### 1. Rule Conformance
- Deployment on roll of **1 (Dhayam)** is authentic. ✅
- Entry at North Gate (5, 7) is the canonical opening gate. ✅
- `turnEnded=True`, no extra roll — correct for a plain deploy. ✅

### 2. Motion & Waypoint Integrity
- Waypoints: `[{'x': 5, 'y': 5}]` — **1 hop**, matching rollValue 1. ✅ (count)
- **Geometry FAIL:** The piece is stated to deploy at **(5, 7)**, but the emitted waypoint is **(5, 5)**. A deployment hop should land on or adjacent to the gate cell (5, 7), not two cells away at (5, 5). The waypoint does not correspond to the declared target cell.

### 3. Step Verdict
**FAIL** — Rule logic is correct, but the motion waypoint (5, 5) contradicts the declared deployment cell (5, 7). Waypoint integrity is broken.

---

## Step 2 — Deployment (Vaigal 5), Player 0, Piece 1

### 1. Rule Conformance
- Deployment on roll of **5 (Vaigal)** is authentic. ✅
- Second coin released to North Gate (5, 7) — consistent with traditional opening. ✅
- `turnEnded=True` — acceptable. ✅

### 2. Motion & Waypoint Integrity
- Waypoints: `[{'x': 5, 'y': 5}]` — **1 hop**, but rollValue is **5**. ❌
- **Count FAIL:** A roll of 5 should consume 5 hops (or the engine must explicitly declare a deployment shortcut). Only 1 waypoint is emitted.
- **Geometry FAIL:** Same as Step 1 — waypoint (5, 5) ≠ declared gate (5, 7).

### 3. Step Verdict
**FAIL** — Waypoint count (1) does not match roll value (5), and the waypoint coordinate contradicts the declared gate cell.

---

## Step 3 — Outer Track Movement, Player 0, Piece 0

### 1. Rule Conformance
- Outer track progression from North Gate into the East arm is authentic. ✅
- Roll 4, `turnEnded=True`, no capture — correct. ✅

### 2. Motion & Waypoint Integrity
- Narrative claims destination **(6, 12)** via (6,9)→(6,10)→(6,11)→(6,12).
- Emitted waypoints: `(6,5), (6,4), (6,3), (6,2)` — **4 hops**. ✅ (count)
- **Geometry FAIL:** The narrative path moves *increasing* y (9→12), while the emitted waypoints move *decreasing* y (5→2). These are opposite directions along the same column. The engine's actual motion does not match the described motion.
- Additionally, the starting point (5, 7) → first waypoint (6, 5) is a **diagonal jump**, violating the cell-by-cell orthogonal hop rule.

### 3. Step Verdict
**FAIL** — Hop count is correct (4), but direction is inverted versus the narrative, and the first hop is diagonal (illegal).

---

## Step 4 — Opponent Deployment, Player 1, Piece 0

### 1. Rule Conformance
- Player 1 deploys at South Gate (9, 7) on roll 1. ✅
- `target=28` is consistent with outerIndex 41 offset notation. ✅
- `turnEnded=True` — correct. ✅

### 2. Motion & Waypoint Integrity
- Waypoints: `[{'x': 9, 'y': 9}]` — **1 hop**, matching roll 1. ✅ (count)
- **Geometry FAIL:** Declared gate is **(9, 7)**, but waypoint is **(9, 9)**. Off by 2 cells in y. The deployment hop does not land on the declared gate.

### 3. Step Verdict
**FAIL** — Waypoint (9, 9) contradicts declared South Gate (9, 7).

---

## Step 5 — Capture (Vettu), Player 0, Piece 0

### 1. Rule Conformance
- Capture on roll 2, `cutPieces=[{owner:1, pieceId:0}]`, `extraRollGranted=True`, `hasVettu=True`, `turnEnded=False` — all authentic Vettu semantics. ✅
- Opponent sent home — correct. ✅

### 2. Motion & Waypoint Integrity
- Narrative: piece at (6, 12) hops 2 cells to (6, 14).
- Emitted waypoints: `(6,1), (6,0)` — **2 hops**. ✅ (count)
- **Geometry FAIL:** Waypoints (6,1)→(6,0) are nowhere near the declared capture cell (6, 14). The capture is claimed at (6,14) but the motion terminates at (6,0). The captured piece's location cannot be reconciled with the emitted path.
- **Direction FAIL:** Narrative moves +y (12→14); engine moves −y (1→0).

### 3. Step Verdict
**FAIL** — Vettu rule logic is correct, but the motion waypoints are geometrically irreconcilable with the declared capture cell (6, 14).

---

## Step 6 — Inner Track Entry, Player 0, Piece 0

### 1. Rule Conformance
- Inner track entry after Vettu is authentic. ✅
- Roll 2, `turnEnded=True` — acceptable. ✅

### 2. Motion & Waypoint Integrity
- Waypoints: `(0,7), (1,7)` — **2 hops**, matching roll 2. ✅ (count)
- **Geometry PASS (partial):** The path (0,7)→(1,7) is a legal orthogonal step along the inner row toward center. ✅
- **Consistency FAIL:** The narrative claims entry from (0,7)→(1,7), which matches the waypoints — but this contradicts the piece's prior position (6,14) from Step 5. The piece teleports from (6,14) to (0,7) with no connecting motion.

### 3. Step Verdict
**FAIL** — Waypoint geometry is internally legal, but the piece's position is discontinuous with Step 5 (teleport from (6,14) to (0,7)).

---

## Step 7 — Pazham (Center Finish), Player 0, Piece 0

### 1. Rule Conformance
- Finish into Center Home (7, 7) on roll 1 is authentic. ✅
- Transition to finished state — correct. ✅
- `turnEnded=True` — correct. ✅

### 2. Motion & Waypoint Integrity
- Waypoints: `(6,7), (7,7)` — **2 hops**, but rollValue is **1**. ❌
- **Count FAIL:** Roll 1 should consume 1 hop; 2 waypoints are emitted.
- **Geometry PASS (partial):** The path (6,7)→(7,7) is a legal orthogonal step into the center. ✅
- **Consistency:** Starting at (6,7) is consistent with Step 6 ending at (1,7) only if the piece had advanced along the inner row — but no such motion was logged.

### 3. Step Verdict
**FAIL** — Waypoint count (2) exceeds roll value (1), and the starting cell (6,7) is not continuous with Step 6's endpoint (1,7).

---

## Summary Table

| Step | Action | Rule Conformance | Waypoint Count | Waypoint Geometry | Verdict |
|---|---|---|---|---|---|
| 1 | Deploy Dhayam 1 | ✅ | ✅ (1=1) | ❌ (5,5)≠(5,7) | **FAIL** |
| 2 | Deploy Vaigal 5 | ✅ | ❌ (1≠5) | ❌ (5,5)≠(5,7) | **FAIL** |
| 3 | Outer Move 4 | ✅ | ✅ (4=4) | ❌ direction inverted, diagonal start | **FAIL** |
| 4 | Opponent Deploy | ✅ | ✅ (1=1) | ❌ (9,9)≠(9,7) | **FAIL** |
| 5 | Vettu Capture | ✅ | ✅ (2=2) | ❌ (6,0)≠(6,14) | **FAIL** |
| 6 | Inner Entry | ✅ | ✅ (2=2) | ⚠️ legal but teleport | **FAIL** |
| 7 | Pazham Finish | ✅ | ❌ (2≠1) | ⚠️ legal but discontinuous | **FAIL** |

---

## Overall Simulation Verdict

### **FAIL — Engine & Motion Fidelity Not Verified**

**Rule logic layer:** ✅ **PASS**
All seven steps correctly implement the *rules* of Daayakattai: Dhayam/Vaigal deployment, outer track progression, Vettu capture with `hasVettu` unlock and extra roll, inner track entry, and Pazham center finish. The state machine (`turnEnded`, `extraRollGranted`, `cutPieces`, `hasVettu`) behaves authentically.

**Motion & waypoint layer:** ❌ **FAIL**
The animation/telemetry layer is fundamentally broken:

1. **Systematic coordinate offset:** Deployment waypoints are consistently 2 cells off from declared gate cells ((5,5) vs (5,7); (9,9) vs (9,7)).
2. **Direction inversions:** Steps 3 and 5 move in the opposite y-direction from the narrative.
3. **Roll/hop mismatches:** Steps 2 and 7 emit waypoint counts that do not equal the consumed roll value.
4. **Position discontinuities:** Pieces teleport between steps (Step 5→6: (6,14)→(0,7); Step 6→7: (1,7)→(6,7)).
5. **Illegal diagonal hop:** Step 3 begins with a diagonal (5,7)→(6,5).

**Root cause hypothesis:** The engine appears to be rendering waypoints from a *different coordinate frame* (possibly a mirrored or rotated board, or a 0-indexed vs 1-indexed confusion) than the one used to declare logical cells. The narrative notes and the emitted waypoints are describing two different boards.

**Recommendation:** Reconcile the logical cell coordinate system with the animation waypoint generator. Until the waypoint stream matches the declared cells, hop counts, and orthogonal adjacency, the simulation cannot be certified as a faithful Daayakattai motion model.