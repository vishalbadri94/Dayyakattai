import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/daayakattai_board.dart';

Future<void> _renderAndSaveFrame(
  WidgetTester tester,
  DaayakattaiGame game,
  List<String> outputPaths, {
  String? movingPieceKey,
  BoardCoordinate? moveFromCell,
  List<BoardCoordinate>? moveWaypoints,
  double moveProgress = 0.0,
}) async {
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(1000, 1000);

    final painter = DaayakattaiBoardPainter(
      game: game,
      validPieceKeys: const {},
      pulse: 0.5,
      movingPieceKey: movingPieceKey,
      moveFromCell: moveFromCell,
      moveWaypoints: moveWaypoints,
      moveProgress: moveProgress,
    );

    painter.paint(canvas, size);

    final picture = recorder.endRecording();
    final img = await picture.toImage(1000, 1000);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();

    for (final path in outputPaths) {
      final file = File(path);
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes);
    }
  });
}

void main() {
  testWidgets('Generate 14 High-Resolution Visual Capture Frames for Gameplay Demo',
      (WidgetTester tester) async {
    const artifactDir =
        r'C:\Users\visha\.gemini\antigravity-ide\brain\6a9ef46e-ce20-462e-aa12-062542410bac\captures';
    const docsDir = r'c:\Users\visha\Desktop\Dayyakattai\docs\captures';

    List<String> getPaths(String frameName) => [
          '$artifactDir/$frameName',
          '$docsDir/$frameName',
        ];

    // =========================================================================
    // Frame 01: Initial Setup (All 4 colors in their home quadrants)
    // =========================================================================
    final game = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 4);
    await _renderAndSaveFrame(tester, game, getPaths('frame_01_initial_home_setup.png'));

    // =========================================================================
    // Frame 02: Roll 1 (Dhayam) - Player 0 (Red) Deploys to North Gate (5, 7)
    // =========================================================================
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 0);
    await _renderAndSaveFrame(tester, game, getPaths('frame_02_dhayam_1_red_deploy.png'));

    // =========================================================================
    // Frame 03: Multi-Color Deployment (Blue East, Green South, Purple West)
    // =========================================================================
    game.debugSetupPiece(1, 0, PieceState.outer, pathStep: 0); // East Gate (7, 9)
    game.debugSetupPiece(2, 0, PieceState.outer, pathStep: 0); // South Gate (9, 7)
    game.debugSetupPiece(3, 0, PieceState.outer, pathStep: 0); // West Gate (7, 5)
    await _renderAndSaveFrame(tester, game, getPaths('frame_03_all_four_colors_deployed.png'));

    // =========================================================================
    // Frame 04: Roll 2 - Red Moves Outward Along Runway: (5, 7) -> (3, 7)
    // =========================================================================
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 2);
    await _renderAndSaveFrame(tester, game, getPaths('frame_04_roll_2_red_runway_move.png'));

    // =========================================================================
    // Frame 05: Roll 3 - Red Climbs to North Tip (0, 7) (pathStep 5)
    // =========================================================================
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 5);
    await _renderAndSaveFrame(tester, game, getPaths('frame_05_roll_3_red_north_tip.png'));

    // =========================================================================
    // Frame 06: Roll 4 - Blue Moves Along East Runway: (7, 9) -> (7, 13)
    // =========================================================================
    game.debugSetupPiece(1, 0, PieceState.outer, pathStep: 4);
    await _renderAndSaveFrame(tester, game, getPaths('frame_06_roll_4_blue_runway_move.png'));

    // =========================================================================
    // Frame 07: Roll 5 (Vaigal) - Green Advances to South Tip (14, 7) (pathStep 5)
    // =========================================================================
    game.debugSetupPiece(2, 0, PieceState.outer, pathStep: 5);
    await _renderAndSaveFrame(tester, game, getPaths('frame_07_roll_5_vaigal_green_south_tip.png'));

    // =========================================================================
    // Frame 08: Roll 6 - Purple Traverses Around West Tip onto Perimeter (pathStep 7)
    // =========================================================================
    game.debugSetupPiece(3, 0, PieceState.outer, pathStep: 7);
    await _renderAndSaveFrame(tester, game, getPaths('frame_08_roll_6_purple_perimeter_turn.png'));

    // =========================================================================
    // Frame 09: Roll 12 (Dhayam Dhayam) - Red Surges 12 Cells Clockwise along East Arm
    // =========================================================================
    // Step 5 (North Tip) + 12 = pathStep 17 (along East arm)
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 17);
    await _renderAndSaveFrame(tester, game, getPaths('frame_09_roll_12_red_surge.png'));

    // =========================================================================
    // Frame 10: Jodu (Pair Defense) - Red Deploys Coin 1 & Joins Coin 0 at outer cell 5
    // =========================================================================
    // Both Red pieces on outerTrack[5] (step 10 for Red)
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 10);
    game.debugSetupPiece(0, 1, PieceState.outer, pathStep: 10);
    await _renderAndSaveFrame(tester, game, getPaths('frame_10_jodu_pair_defense_formation.png'));

    // =========================================================================
    // Frame 11: Opponent Approach Blocked by Jodu (Blue blocked behind Red Jodu)
    // =========================================================================
    // Blue Coin 0 is approaching at outerTrack[4]
    // Blue start is outerTrack[14]. To be at outerTrack[4]: (4 - 14 + 56) % 56 = 46. pathStep = 5 + 46 = 51.
    game.debugSetupPiece(1, 0, PieceState.outer, pathStep: 51);
    await _renderAndSaveFrame(tester, game, getPaths('frame_11_blue_blocked_by_red_jodu.png'));

    // =========================================================================
    // Frame 12: Tactical Capture (Vettu) - Red Lands on Isolated Blue Coin on Unsafe Cell
    // =========================================================================
    // Reset Jodu: Red Coin 1 moves elsewhere, Red Coin 0 is at outerTrack[12] (pathStep 17).
    // Blue Coin 1 is at outerTrack[12]. Red lands on Blue, cutting Blue back home!
    game.debugSetupPiece(1, 0, PieceState.home); // Blue cut home!
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 17);
    game.players[0].hasVettu = true; // Vettu unlocked!
    await _renderAndSaveFrame(tester, game, getPaths('frame_12_tactical_vettu_capture.png'));

    // =========================================================================
    // Frame 13: Extra Roll Consumption After Vettu - Red Surges to South-East Track
    // =========================================================================
    game.debugSetupPiece(0, 0, PieceState.outer, pathStep: 22);
    await _renderAndSaveFrame(tester, game, getPaths('frame_13_vettu_bonus_roll_advance.png'));

    // =========================================================================
    // Frame 14: Pazham (Finished) - Red Lands Exactly at Starting Gate (5, 7) (pathStep 66)
    // =========================================================================
    game.debugSetupPiece(0, 0, PieceState.finished, pathStep: 66);
    await _renderAndSaveFrame(tester, game, getPaths('frame_14_pazham_finish_victory.png'));

    print('Successfully generated all 14 visual capture frames!');
  });
}
