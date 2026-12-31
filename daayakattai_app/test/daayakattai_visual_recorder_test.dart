import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/daayakattai_board.dart';

Future<void> _renderAndSave(
  WidgetTester tester,
  DaayakattaiGame game,
  String filePath, {
  String? movingPieceKey,
  BoardCoordinate? moveFromCell,
  List<BoardCoordinate>? moveWaypoints,
  double moveProgress = 0.0,
}) async {
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(800, 800);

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
    final img = await picture.toImage(800, 800);
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);

    final file = File(filePath);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(byteData!.buffer.asUint8List());
  });
}

void main() {
  testWidgets('Visual recorder - Clockwise outer track and movement verification',
      (WidgetTester tester) async {
    const artifactDir =
        r'C:\Users\visha\.gemini\antigravity-ide\brain\07b6271f-ce57-4c14-b74f-84bd98ec7eb3';

    // 1. Initial board state with 4 coins per player
    final game4 = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 4);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_00_initial_yard.png',
    );

    // 2. Deploy Player 0 coin at Circled Start Gate (5, 7) - step 0
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 0);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_01_deploy_gate.png',
    );

    // 3. Move outward along central runway to North Tip (0, 7) - step 5
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 5);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_02_north_tip.png',
    );

    // 4. Move clockwise along East arm to East Tip (7, 14) - step 19
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 19);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_03_east_tip.png',
    );

    // 5. Move clockwise along South arm to South Tip (14, 7) - step 33
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 33);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_04_south_tip.png',
    );

    // 6. Move clockwise along West arm to West Tip (7, 0) - step 47
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 47);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_05_west_tip.png',
    );

    // 7. Complete full 56-cell circuit back to North Tip (0, 7) - step 61
    game4.debugSetupPiece(0, 0, PieceState.outer, outerSteps: 61);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_06_home_entrance.png',
    );

    // 8. With Vettu achieved, coin descends back to identical Start/End Gate (5, 7) - step 66 [WON]
    game4.players[0].hasVettu = true;
    game4.debugSetupPiece(0, 0, PieceState.finished, outerSteps: 66);
    await _renderAndSave(
      tester,
      game4,
      '$artifactDir/clockwise_step_07_pazham_finish.png',
    );

    // 9. Board state with 6 coins per player
    final game6 = DaayakattaiGame(mode: GameMode.fourPlayer, coinsPerPlayer: 6);
    await _renderAndSave(
      tester,
      game6,
      '$artifactDir/clockwise_6_coins_yard.png',
    );

    print('Successfully generated all 9 high-resolution visual frames!');
  });
}
