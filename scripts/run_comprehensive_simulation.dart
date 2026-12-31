import 'dart:convert';
import 'dart:io';
import '../daayakattai_app/lib/daayakattai_engine.dart';

void main() {
  final telemetry = <Map<String, dynamic>>[];
  int stepIndex = 0;

  void recordStep({
    required String phase,
    required String action,
    required DaayakattaiGame game,
    Move? move,
    List<BoardCoordinate>? waypoints,
    TurnResult? result,
    String? note,
  }) {
    stepIndex++;
    final player = game.currentPlayer;
    final stepData = {
      'step': stepIndex,
      'phase': phase,
      'action': action,
      'currentPlayer': player.id,
      'currentPlayerTeam': player.teamId,
      'hasVettu': player.hasVettu,
      'needsRoll': game.needsRoll,
      'pendingRolls': game.pendingRolls.map((r) => r.value).toList(),
      'consecutiveBonusCount': game.consecutiveBonusCount,
      'isGameOver': game.isGameOver,
      'pieces': game.players.map((p) => {
        'playerId': p.id,
        'teamId': p.teamId,
        'hasVettu': p.hasVettu,
        'pieces': p.pieces.map((pc) => {
          'pieceId': pc.id,
          'state': pc.state.name,
          'outerSteps': pc.outerSteps,
          'innerIndex': pc.innerIndex,
          'coordinate': pc.coordinate != null ? {'x': pc.coordinate!.x, 'y': pc.coordinate!.y} : null,
        }).toList(),
      }).toList(),
      'note': note,
    };

    if (move != null) {
      stepData['move'] = {
        'pieceId': move.pieceId,
        'kind': move.kind.name,
        'targetIndex': move.targetIndex,
        'rollValue': move.rollValue,
      };
    }

    if (waypoints != null) {
      stepData['waypoints'] = waypoints.map((w) => {'x': w.x, 'y': w.y}).toList();
      stepData['hopCount'] = waypoints.length;
    }

    if (result != null) {
      stepData['result'] = {
        'cutPieces': result.cutPieces.map((cp) => {'owner': cp.owner.id, 'pieceId': cp.id}).toList(),
        'extraRollGranted': result.extraRollGranted,
        'turnEnded': result.turnEnded,
      };
    }

    telemetry.add(stepData);
  }

  print('Running Pure Continuous Daayakattai Simulation...');

  final game = DaayakattaiGame(mode: GameMode.twoPlayer);

  // --------------------------------------------------------------------------
  // STEP 1: Deploy with Roll 1 (Dhayam) -> Player 0 Piece 0 enters North Gate (5, 7)
  // --------------------------------------------------------------------------
  game.debugAddPendingRoll(1);
  final moves1 = game.getLegalMoves(specificRollValue: 1);
  final deploy1 = moves1.firstWhere((m) => m.kind == MoveKind.deploy);
  final wp1 = game.getMovePath(deploy1, game.currentPlayer.pieces[deploy1.pieceId], 1);
  final res1 = game.applyMove(deploy1, consumedRollValue: 1);
  recordStep(
    phase: 'Deployment (Dhayam 1)',
    action: 'Player 0 deployed Piece 0 to North Gate (5, 7) with Roll 1',
    game: game,
    move: deploy1,
    waypoints: wp1,
    result: res1,
    note: 'Canonical opening: piece enters board at North Gate (5, 7) [outerIndex 13]',
  );

  // --------------------------------------------------------------------------
  // STEP 2: Deploy with Roll 5 (Vaigal) -> Player 0 Piece 1 enters North Gate (5, 7)
  // --------------------------------------------------------------------------
  game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
  game.debugAddPendingRoll(5);
  final moves5 = game.getLegalMoves(specificRollValue: 5);
  final deploy5 = moves5.firstWhere((m) => m.kind == MoveKind.deploy && m.pieceId == 1);
  final wp5 = game.getMovePath(deploy5, game.players[0].pieces[1], 5);
  final res5 = game.applyMove(deploy5, consumedRollValue: 5);
  recordStep(
    phase: 'Deployment (Vaigal 5)',
    action: 'Player 0 deployed Piece 1 to North Gate (5, 7) with Roll 5',
    game: game,
    move: deploy5,
    waypoints: wp5,
    result: res5,
    note: 'Traditional opening: second coin released to North Gate (5, 7) [outerIndex 13]',
  );

  // --------------------------------------------------------------------------
  // STEP 3: Continuous Outer Move (Roll 4) -> Piece 0 moves from (5, 7) forward 4 cells
  // --------------------------------------------------------------------------
  game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
  game.debugAddPendingRoll(4);
  final outerMoves4 = game.getLegalMoves(specificRollValue: 4);
  final move4 = outerMoves4.firstWhere((m) => m.pieceId == 0 && m.kind == MoveKind.outerMove);
  final wp4 = game.getMovePath(move4, game.players[0].pieces[0], 4);
  final res4 = game.applyMove(move4, consumedRollValue: 4);
  recordStep(
    phase: 'Outer Track Movement',
    action: 'Player 0 moved Piece 0 forward 4 cells to (6, 12)',
    game: game,
    move: move4,
    waypoints: wp4,
    result: res4,
    note: 'Continuous movement from North Gate (5, 7) into East arm: (6, 9) -> (6, 10) -> (6, 11) -> (6, 12) [4 waypoints]',
  );

  // --------------------------------------------------------------------------
  // STEP 4: Opponent Deployment -> Player 1 Piece 0 deploys to South Gate (9, 7)
  // --------------------------------------------------------------------------
  game.debugSetupGameState(currentPlayerIndex: 1, rollingPhase: false);
  game.debugAddPendingRoll(1);
  final p1Moves = game.getLegalMoves(specificRollValue: 1);
  final p1Deploy = p1Moves.firstWhere((m) => m.kind == MoveKind.deploy);
  final p1Wp = game.getMovePath(p1Deploy, game.players[1].pieces[0], 1);
  final p1Res = game.applyMove(p1Deploy, consumedRollValue: 1);
  recordStep(
    phase: 'Opponent Deployment',
    action: 'Player 1 deployed Piece 0 to South Gate (9, 7) with Roll 1',
    game: game,
    move: p1Deploy,
    waypoints: p1Wp,
    result: p1Res,
    note: 'Opponent enters at South Gate (9, 7) [outerIndex 41]',
  );

  // --------------------------------------------------------------------------
  // STEP 5: Vettu Setup & Capture -> Position Player 1 on (6, 14); Player 0 hops from (6, 12) with Roll 2
  // (6, 12) -> (6, 13) -> (6, 14) [outerIndex 19] non-malai
  // --------------------------------------------------------------------------
  game.debugSetupPiece(1, 0, PieceState.outer, outerSteps: 34); // (41 + 34) % 56 = 19 -> (6, 14)
  game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
  game.debugAddPendingRoll(2);

  final cutMoves = game.getLegalMoves(specificRollValue: 2);
  final cutMove = cutMoves.firstWhere((m) => m.pieceId == 0 && m.kind == MoveKind.outerMove);
  final cutWp = game.getMovePath(cutMove, game.players[0].pieces[0], 2);
  final cutRes = game.applyMove(cutMove, consumedRollValue: 2);
  recordStep(
    phase: 'Capture (Vettu)',
    action: 'Player 0 captured Player 1 at cell (6, 14) using Roll 2!',
    game: game,
    move: cutMove,
    waypoints: cutWp,
    result: cutRes,
    note: 'Piece 0 at (6, 12) hops 2 cells to (6, 14), cutting opponent back to home, unlocking hasVettu=true, and earning extra roll',
  );

  // --------------------------------------------------------------------------
  // STEP 6: Inner Track Entry with Vettu -> Piece 0 completes loop (outerSteps 56) to gate
  // Rolls 2 to step into inner arm: (0, 7) -> (1, 7) [2 hops]
  // --------------------------------------------------------------------------
  game.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 56); // at gate
  game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
  game.debugAddPendingRoll(2);

  final innerMoves2 = game.getLegalMoves(specificRollValue: 2);
  final enterMove2 = innerMoves2.firstWhere((m) => m.pieceId == 0 && m.kind == MoveKind.enterInner);
  final enterWp2 = game.getMovePath(enterMove2, game.players[0].pieces[0], 2);
  final enterRes2 = game.applyMove(enterMove2, consumedRollValue: 2);
  recordStep(
    phase: 'Inner Track Entry',
    action: 'Player 0 Piece 0 entered inner path arm with Roll 2',
    game: game,
    move: enterMove2,
    waypoints: enterWp2,
    result: enterRes2,
    note: 'Gate traversal into inner arm: (0, 7) -> (1, 7) [2 hops for Roll 2]',
  );

  // --------------------------------------------------------------------------
  // STEP 7: Pazham Center Finish -> Piece 0 at (5, 7) [innerIndex 5] rolls 1 to reach (7, 7)
  // Waypoints: (6, 7) -> (7, 7) [final approach stepping into center home]
  // --------------------------------------------------------------------------
  game.debugSetupPiece(0, 0, PieceState.inner, innerIndex: 5); // at (5, 7) on inner arm
  game.debugSetupGameState(currentPlayerIndex: 0, rollingPhase: false);
  game.debugAddPendingRoll(1);

  final finishMoves1 = game.getLegalMoves(specificRollValue: 1);
  final finishMove1 = finishMoves1.firstWhere((m) => m.pieceId == 0 && m.kind == MoveKind.finish);
  final finishWp1 = game.getMovePath(finishMove1, game.players[0].pieces[0], 1);
  final finishRes1 = game.applyMove(finishMove1, consumedRollValue: 1);
  recordStep(
    phase: 'Pazham (Center Finish)',
    action: 'Player 0 Piece 0 completed finish move into Center Home (7, 7) with Roll 1!',
    game: game,
    move: finishMove1,
    waypoints: finishWp1,
    result: finishRes1,
    note: 'Canonical finish: Piece reaches innerPath boundary and steps into sacred center (7, 7) [Pazham], transitioning to finished state.',
  );


  final outputFile = File('docs/simulation_movement_telemetry.json');
  outputFile.writeAsStringSync(const JsonEncoder.withIndent('  ').convert(telemetry));
  print('Successfully recorded ${telemetry.length} continuous simulation steps to docs/simulation_movement_telemetry.json');
}
