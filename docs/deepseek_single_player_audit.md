# Daayakattai NPC Turn Loop Audit

Below is a focused audit against your five questions, with concrete minimal fixes.

---

## 1. NPC loop stall / deadlock / freeze

**Yes — there are several stall paths.**

### 1a. `_npcActing` is a single boolean, not a per-turn guard

`_scheduleNpcAction()` sets `_npcActing = true`, then inside the delayed callback it sets `_npcActing = false` **before** calling `_rollDice` / `_executeMove`. That means:

- `_rollDice(fromNpc: true)` → `setState` → `_isDiceRolling = true`. The dice animation completes elsewhere and eventually calls `_handleMoveStatus` (or a roll-complete handler) which calls `_scheduleNpcAction()` again. Fine.
- But if the dice roll animation **never completes** (e.g. widget disposed mid-roll, or `_isDiceRolling` never reset), `_scheduleNpcAction` will be re-entered with `_npcActing == false` and `_game.needsRoll == true` and `_isDiceRolling == true` → the `if (_game.needsRoll && !_isDiceRolling)` branch is skipped, the `else if (_game.hasPendingRolls ...)` branch is skipped, and it falls into `else { _npcActing = false; }` — **silent no-op, permanent stall**.

### 1b. `_executeMove` schedules the animation via `Future.delayed(200ms)` with no re-entry guard

If `_scheduleNpcAction` fires again during that 200 ms window (e.g. from a stray `_handleMoveStatus` or a rebuild), you can get two `_moveController.forward(from: 0)` calls. The second one restarts the animation, `_pendingMove` is overwritten, and the first move is silently dropped — the game state and the animation desync.

### 1c. `_handleMoveStatus` calls `_scheduleNpcAction()` unconditionally

After a **human** move, `_scheduleNpcAction()` is called. It correctly returns early because `_isCurrentPlayerNpc()` is false. Good. But after an **NPC** move, it's called while `_npcActing` is `false` (because `_executeMove`'s caller already reset it). So it re-enters, sets `_npcActing = true`, and schedules another 700 ms delay. That's the intended path — but it means **every NPC action has a 700 ms + 200 ms + animation-duration latency**, and any missed callback = permanent freeze.

### 1d. `playTurn` (the static helper) is dead code in this flow

`_scheduleNpcAction` does **not** call `NpcPlayerService.playTurn`. It re-implements a single-step version. So the `while` loop in `playTurn` is never exercised by the board. That's fine, but it means the two code paths can drift — and they already have (see §2).

### Fix 1 — make `_npcActing` a real re-entrancy guard and add a watchdog

```dart
Timer? _npcWatchdog;

void _scheduleNpcAction() {
  if (!mounted || _game.isGameOver || !_isCurrentPlayerNpc() || _npcActing) return;
  _npcActing = true;

  // Watchdog: if nothing progresses in 3s, force a re-schedule.
  _npcWatchdog?.cancel();
  _npcWatchdog = Timer(const Duration(seconds: 3), () {
    if (!mounted) return;
    _npcActing = false;
    _scheduleNpcAction();
  });

  Future.delayed(const Duration(milliseconds: 700), () {
    if (!mounted || _game.isGameOver || !_isCurrentPlayerNpc()) {
      _npcActing = false;
      _npcWatchdog?.cancel();
      return;
    }

    if (_game.needsRoll && !_isDiceRolling) {
      // Do NOT clear _npcActing here — the roll completion path
      // (_handleMoveStatus / roll-complete) will clear it.
      _rollDice(fromNpc: true);
    } else if (_game.hasPendingRolls && !_moveController.isAnimating) {
      final move = NpcPlayerService.selectMove(_game, _npcDifficulty);
      if (move != null) {
        final piece = _game.currentPlayer.pieces[move.pieceId];
        _executeMove(move, piece);   // _handleMoveStatus clears _npcActing
      } else {
        _npcActing = false;
        _npcWatchdog?.cancel();
        _manualSkip();
      }
    } else {
      // Transient state (dice rolling / animating) — let the
      // completion callback re-enter. Watchdog covers the stuck case.
    }
  });
}
```

And in `_handleMoveStatus`, clear the guard **before** re-scheduling:

```dart
_npcActing = false;
_npcWatchdog?.cancel();
_scheduleNpcAction();
```

Also cancel the watchdog in `dispose()`.

---

## 2. Roll consumption: `move.rollValue` vs `consumedRollValue`

This is the **most serious correctness bug**.

In `_executeMove`:

```dart
final rollUsed = move.rollValue > 0
    ? move.rollValue
    : (_selectedRollValue ?? (_game.hasPendingRolls ? _game.pendingRolls.first.value : 1));
final waypoints = _game.getMovePath(move, piece, rollUsed);
```

So the **animation path** is computed from `move.rollValue` (or a fallback).

In `_handleMoveStatus`:

```dart
final result = _game.applyMove(_pendingMove!, consumedRollValue: _selectedRollValue);
```

So the **engine** consumes `_selectedRollValue`, which is a *different* value.

### When do they diverge?

- **NPC path**: `_executeMove` is called from `_scheduleNpcAction` with a `move` from `NpcPlayerService.selectMove`. `_selectedRollValue` is **never set** for NPCs (it's only set in `_handleMoveStatus` after a human move, or in `_rollDice`'s caller). So `_selectedRollValue` is likely `null` → `applyMove` gets `consumedRollValue: null` → engine falls back to its own default (probably `pendingRolls.first.value`). If `move.rollValue` was a *specific* roll (e.g. the NPC chose to use the 6 instead of the 1), the engine may consume the wrong one.
- **Human path**: `_selectedRollValue` is set when the human taps a die. `move.rollValue` is set by `getLegalMoves` for that die. They *should* match — but if the human taps a die, then the board rebuilds and `_selectedRollValue` is cleared (e.g. by `_updateHighlights`), the animation uses `move.rollValue` but the engine consumes `null`.

### Fix 2 — single source of truth

Pass the roll value through the pending move, and use it in both places:

```dart
void _executeMove(Move move, Piece piece) {
  final rollUsed = move.rollValue > 0
      ? move.rollValue
      : (_selectedRollValue ??
          (_game.hasPendingRolls ? _game.pendingRolls.first.value : 1));

  // ... existing waypoint / setState code ...

  setState(() {
    // ...
    _pendingMove = move;
    _pendingRollValue = rollUsed;   // NEW field
    // ...
  });
  // ...
}
```

```dart
void _handleMoveStatus(AnimationStatus status) {
  if (status != AnimationStatus.completed) return;
  if (_pendingMove == null) return;

  setState(() {
    final result = _game.applyMove(
      _pendingMove!,
      consumedRollValue: _pendingRollValue,   // was _selectedRollValue
    );
    // ...
    _pendingMove = null;
    _pendingRollValue = null;
    // ...
  });
  // ...
}
```

This guarantees the engine consumes exactly the roll the animation was drawn for.

---

## 3. Bonus rolls (1, 5, 6, 12) for NPCs

`_scheduleNpcAction` **does** handle consecutive bonus rolls, but only via the `_handleMoveStatus` → `_scheduleNpcAction` chain. The chain is:

1. NPC rolls → `_rollDice(fromNpc: true)` → `_isDiceRolling = true`.
2. Dice animation completes → (somewhere) `_isDiceRolling = false` and `_handleMoveStatus` is called? **No** — `_handleMoveStatus` is the *move* animation listener, not the dice listener. There must be a separate dice-complete handler that calls `_scheduleNpcAction`. If that handler doesn't exist or doesn't fire for NPC rolls, the NPC stalls after rolling.

**This is a likely bug.** Check: after `_rollDice`, what sets `_isDiceRolling = false` and re-enters `_scheduleNpcAction`? If it's a `setState` in a dice widget's `onAnimationComplete`, make sure it calls `_scheduleNpcAction()`.

### Fix 3 — explicit dice-complete hook

```dart
void _onDiceRollComplete() {
  if (!mounted) return;
  setState(() => _isDiceRolling = false);
  _npcActing = false;
  _npcWatchdog?.cancel();
  _scheduleNpcAction();
}
```

Call this from wherever the dice animation finishes (both human and NPC — for humans it's a no-op because `_isCurrentPlayerNpc()` is false).

Also: after a bonus roll, `_game.hasPendingRolls` is true and `_game.needsRoll` is false. The NPC branch `else if (_game.hasPendingRolls && !_moveController.isAnimating)` fires. Good. After the move, `applyMove` grants an extra roll → `needsRoll = true` → next `_scheduleNpcAction` rolls again. Good — **provided** the dice-complete hook exists.

---

## 4. NPC with no legal moves (skip)

`_scheduleNpcAction` handles it:

```dart
final move = NpcPlayerService.selectMove(_game, _npcDifficulty);
if (move != null) { ... } else { _manualSkip(); }
```

But `_manualSkip()` is called **without** clearing `_npcActing` first in the current code (it's cleared just before, actually — `_npcActing = false;` then `if (move != null) ... else _manualSkip();`). So `_manualSkip` runs with `_npcActing == false`. If `_manualSkip` calls `_scheduleNpcAction` synchronously (e.g. via `setState` → rebuild → post-frame), you can get a re-entrant call. Usually fine, but fragile.

**Bigger issue**: `_manualSkip` must advance the turn. If it only calls `game.skipCurrentRoll()` and the engine doesn't end the turn when all pending rolls are exhausted, the NPC will loop forever: `needsRoll == false`, `hasPendingRolls == false`, `_scheduleNpcAction` falls into `else { _npcActing = false; }` → stall.

### Fix 4 — make skip explicit and terminal

```dart
void _manualSkip() {
  setState(() {
    _game.skipCurrentRoll();
    _selectedRollValue = null;
    _updateHighlights();
  });
  _npcActing = false;
  _npcWatchdog?.cancel();
  _scheduleNpcAction();
}
```

And ensure `skipCurrentRoll()` in the engine ends the turn when `pendingRolls` is empty (or grants the next roll if bonus). If it doesn't, that's an engine bug — the NPC loop can't fix it.

---

## 5. Human turn → NPC start promptness

`_handleMoveStatus` ends with `_scheduleNpcAction()`. For a human move, `_isCurrentPlayerNpc()` is false → early return. **So the NPC does not start from `_handleMoveStatus`.**

The NPC starts only when something else calls `_scheduleNpcAction()` after the turn passes to the NPC. Candidates:

- `_updateHighlights()` — does it call `_scheduleNpcAction`? Not shown.
- A `setState` rebuild → `addPostFrameCallback` in `initState`? Only fires once.
- The dice-complete handler? Only fires after a roll.

**If nothing calls `_scheduleNpcAction()` after the human's turn ends, the NPC never starts.** This is the classic "human finishes, game freezes" bug.

### Fix 5 — always re-schedule after any turn transition

At the end of `_handleMoveStatus`, replace the unconditional `_scheduleNpcAction()` with a post-frame call so it runs after the rebuild:

```dart
WidgetsBinding.instance.addPostFrameCallback((_) {
  if (!mounted) return;
  _npcActing = false;
  _npcWatchdog?.cancel();
  _scheduleNpcAction();
});
```

This covers both cases:
- Human move → turn passes to NPC → `_scheduleNpcAction` sees `_isCurrentPlayerNpc() == true` → starts.
- NPC move → turn still NPC (bonus) or passes to next NPC → starts.

Also call `_scheduleNpcAction()` from `_updateHighlights()` (or wherever turn state is finalized) as a belt-and-braces measure.

---

## Summary of concrete fixes

| # | Bug | Fix |
|---|-----|-----|
| 1 | `_npcActing` cleared too early → re-entrancy / stall | Keep `_npcActing = true` until the completion callback; add a 3 s watchdog `Timer`. |
| 2 | `move.rollValue` (animation) ≠ `_selectedRollValue` (engine) | Add `_pendingRollValue` field; set in `_executeMove`, read in `_handleMoveStatus`. |
| 3 | Bonus rolls stall if dice-complete doesn't re-enter | Add explicit `_onDiceRollComplete()` that clears `_isDiceRolling`, `_npcActing`, and calls `_scheduleNpcAction()`. |
| 4 | Skip path can loop or stall | `_manualSkip` must clear `_npcActing`, cancel watchdog, and re-schedule; engine must end turn when `pendingRolls` empty. |
| 5 | Human → NPC transition may never fire | Replace trailing `_scheduleNpcAction()` with `addPostFrameCallback` that clears guard and re-schedules. |

The single highest-impact change is **#2** (roll consumption mismatch) — it silently corrupts game state and is invisible in playtesting until a specific die combination occurs. **#5** is the most likely cause of "game freezes after human turn." **#1** and **#3** are the most likely causes of "NPC freezes mid-turn."