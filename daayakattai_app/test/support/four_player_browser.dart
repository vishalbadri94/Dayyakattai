// Local QA entry point only. Never included by lib/main.dart.
// Exposes read-only state to test real browser taps; no mutation bridge.
import 'dart:convert';
import 'dart:js_interop';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:daayakattai_app/daayakattai_board.dart';
import 'package:daayakattai_app/daayakattai_engine.dart';
import 'package:daayakattai_app/services/npc_player_service.dart';

@JS('gameQaSnapshot')
external set qaSnapshot(JSFunction callback);
final rootKey = GlobalKey();
Offset? lastPointer;

// Reproduce the saved browser hit-test position without replaying a match.
void restoreHitTestPosition() {
  Element? boardElement;
  DaayakattaiGame? game;
  void visit(Element element) {
    if(element.widget is DaayakattaiBoard) boardElement=element;
    final widget=element.widget;
    if(widget is CustomPaint && widget.painter is DaayakattaiBoardPainter) {
      game=(widget.painter! as DaayakattaiBoardPainter).game;
    }
    element.visitChildren(visit);
  }
  visit(rootKey.currentContext! as Element);
  final states=[['inner:65','outer:6','outer:0','home:0'],
    ['outer:12','finished:66','outer:0','home:0'],
    ['outer:0','outer:15','home:0','home:0'],
    ['outer:53','outer:0','outer:0','home:0']];
  for(var player=0;player<4;player++) {
    for(var piece=0;piece<4;piece++) {
      final parts=states[player][piece].split(':');
      game!.debugSetupPiece(player,piece,PieceState.values.byName(parts[0]),pathStep:int.parse(parts[1]));
    }
  }
  game!.players[0].hasVettu=true;
  game!.players[1].hasVettu=true;
  game!.debugSetupGameState(currentPlayerIndex:1,rollingPhase:false,customRolls:[6,5,3]);
  // ignore: invalid_use_of_protected_member
  (boardElement! as StatefulElement).state.setState(() {});
}

void main() {
  // Speed only animations for the long control-flow test. Normal-time perf
  // visits omit this query. Timers and the engine rules remain unchanged.
  if (Uri.base.queryParameters['fast'] == '1') timeDilation = 0.05;
  qaSnapshot = (() => jsonEncode(snapshot())).toJS;
  runApp(MaterialApp(
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
          key: rootKey,
          body: Listener(onPointerUp:(event)=>lastPointer=event.position, child: DaayakattaiBoard(
              initialMode: GameMode.fourPlayer,
              coinsPerPlayer: 4,
              random: Random(2026))))));
  if(Uri.base.queryParameters['scenario']=='hit') {
    WidgetsBinding.instance.addPostFrameCallback((_)=>restoreHitTestPosition());
  }
}

Map<String, dynamic> snapshot() {
  CustomPaint? canvas;
  Element? canvasElement;
  FilledButton? rollButton;
  final texts = <String>[];
  void visit(Element element) {
    final widget = element.widget;
    if (widget is CustomPaint && widget.painter is DaayakattaiBoardPainter) {
      canvas = widget;
      canvasElement = element;
    }
    if (widget is FilledButton && widget.key == const ValueKey('roll-button'))
      rollButton = widget;
    if (widget is Text && widget.data != null) texts.add(widget.data!);
    element.visitChildren(visit);
  }

  final context = rootKey.currentContext;
  if (context == null) return {'ready': false};
  visit(context as Element);
  if (canvas == null) return {'ready': false};
  final painter = canvas!.painter! as DaayakattaiBoardPainter;
  final game = painter.game;
  final box = canvasElement!.findRenderObject()! as RenderBox;
  final rect = DaayakattaiBoardGeometry.boardRect(box.size);
  final move = game.needsRoll
      ? null
      : NpcPlayerService.selectMove(game, NpcDifficulty.medium);
  Map<String, dynamic>? candidate;
  if (move != null) {
    final player = game.currentPlayer;
    final piece = player.pieces[move.pieceId];
    Offset point;
    if (piece.state == PieceState.home) {
      point = DaayakattaiBoardGeometry.homePieceOffset(
          rect, player.armIndex, piece.id);
    } else {
      final coord = piece.coordinate!;
      point = DaayakattaiBoardGeometry.cellCenter(rect, coord.x, coord.y);
      final stack = player.pieces.where((p) => p.coordinate == coord).toList();
      final offset = (stack.indexOf(piece) - (stack.length - 1) / 2) *
          rect.width /
          15 *
          .22;
      point += Offset(offset, offset);
    }
    point = box.localToGlobal(point);
    candidate = {
      'player': move.playerId,
      'piece': move.pieceId,
      'roll': move.rollValue,
      'target': move.targetIndex,
      'kind': move.kind.name,
      'x': point.dx,
      'y': point.dy
    };
  }
  final activeHomeKey = ValueKey('home-name-${game.currentPlayer.armIndex % 4}');
  final activeHomeTexts = <String>[];
  void collectHomeTexts(Element element) {
    final widget = element.widget;
    if (widget is Container && widget.key == activeHomeKey) {
      void collectInner(Element child) {
        final cw = child.widget;
        if (cw is Text && cw.data != null) activeHomeTexts.add(cw.data!);
        child.visitChildren(collectInner);
      }
      element.visitChildren(collectInner);
      return;
    }
    element.visitChildren(collectHomeTexts);
  }
  collectHomeTexts(context);
  return {
    'pointer': lastPointer==null?null:[lastPointer!.dx,lastPointer!.dy],
    'ready': true,
    'player': game.currentPlayerIndex,
    'needsRoll': game.needsRoll,
    'rollEnabled': rollButton?.onPressed != null,
    'over': game.isGameOver,
    'bank': game.pendingRolls.map((r) => r.value).toList(),
    'moving': painter.movingPieceKey,
    'valid': painter.validPieceKeys.toList(),
    'candidate': candidate,
    'rankings': game.finishedRankings,
    'winner': game.winningTeamId,
    'banner': activeHomeTexts,
    'victory': texts.any((t) => t.contains('வெற்றி!')),
    'pieces': game.players
        .map((p) =>
            p.pieces.map((c) => '${c.state.name}:${c.pathStep}').toList())
        .toList(),
  };
}
