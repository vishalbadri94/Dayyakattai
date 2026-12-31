import 'dart:math';

// ---------------------------------------------------------------------------
// Daayakattai 15x15 Pure Dart Game Engine
// Closed-Loop Trajectory Architecture:
//   * Entry Point on 1 (Dhayam): Player's colored inner gate (circled Malai cross)
//   * Outward Leg: Climbs outward along central runway to arm tip (5 steps)
//   * Outer Circuit: Traverses 56-cell outer perimeter clockwise visiting all colors
//   * Return Leg: Re-enters central runway and returns to the EXACT SAME starting square!
//   * Finish: Reaching the starting square (index 66) completes the win (Pazham).
// ---------------------------------------------------------------------------

enum GameMode {
  twoPlayer,
  threePlayer,
  fourPlayer,
  fourPlayerTeams,
  sixPlayerTeams,
  sixPlayerTwoTeams,
  eightPlayerTeams,
  eightPlayerTwoTeams,
  ninePlayerTeams,
  tenPlayerTeams,
  twelvePlayerTeams,
  twelvePlayerThreeTeams,
}

extension GameModeX on GameMode {
  static const List<int> supportedPlayerCounts = [2, 3, 4, 6, 8, 9, 10, 12];

  static List<GameMode> modesForPlayerCount(int count) {
    switch (count) {
      case 2:
        return const [GameMode.twoPlayer];
      case 3:
        return const [GameMode.threePlayer];
      case 4:
        return const [GameMode.fourPlayer, GameMode.fourPlayerTeams];
      case 6:
        return const [GameMode.sixPlayerTeams, GameMode.sixPlayerTwoTeams];
      case 8:
        return const [GameMode.eightPlayerTeams, GameMode.eightPlayerTwoTeams];
      case 9:
        return const [GameMode.ninePlayerTeams];
      case 10:
        return const [GameMode.tenPlayerTeams];
      case 12:
        return const [
          GameMode.twelvePlayerTeams,
          GameMode.twelvePlayerThreeTeams,
        ];
      default:
        return const [GameMode.fourPlayer];
    }
  }

  int get playerCount {
    switch (this) {
      case GameMode.twoPlayer:
        return 2;
      case GameMode.threePlayer:
        return 3;
      case GameMode.fourPlayer:
      case GameMode.fourPlayerTeams:
        return 4;
      case GameMode.sixPlayerTeams:
      case GameMode.sixPlayerTwoTeams:
        return 6;
      case GameMode.eightPlayerTeams:
      case GameMode.eightPlayerTwoTeams:
        return 8;
      case GameMode.ninePlayerTeams:
        return 9;
      case GameMode.tenPlayerTeams:
        return 10;
      case GameMode.twelvePlayerTeams:
      case GameMode.twelvePlayerThreeTeams:
        return 12;
    }
  }

  int get teamCount {
    switch (this) {
      case GameMode.twoPlayer:
      case GameMode.fourPlayerTeams:
      case GameMode.sixPlayerTwoTeams:
      case GameMode.eightPlayerTwoTeams:
      case GameMode.tenPlayerTeams:
        return 2;
      case GameMode.threePlayer:
      case GameMode.sixPlayerTeams:
      case GameMode.ninePlayerTeams:
      case GameMode.twelvePlayerThreeTeams:
        return 3;
      case GameMode.fourPlayer:
      case GameMode.eightPlayerTeams:
      case GameMode.twelvePlayerTeams:
        return 4;
    }
  }

  int get playersPerTeam => playerCount ~/ teamCount;

  bool get isTeamMode => playersPerTeam > 1;

  List<int> get teamArms =>
      teamCount == 2 ? const [0, 2] : List.generate(teamCount, (i) => i);

  String get formationLabel {
    if (!isTeamMode) return 'Individual';
    return '$teamCount Teams × $playersPerTeam';
  }

  String get formationLabelTa {
    if (!isTeamMode) return 'தனி நபர் / Individual';
    return '$teamCount அணிகள் × $playersPerTeam / $teamCount Teams × $playersPerTeam';
  }
}

class BoardCoordinate {
  final int x;
  final int y;

  const BoardCoordinate(this.x, this.y);

  @override
  bool operator ==(Object other) {
    return other is BoardCoordinate && other.x == x && other.y == y;
  }

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

class Board {
  static const int outerLength = 56;
  static const int totalPathLength = 67; // 0 to 66
  static const int stepsToHomeEntrance = 61; // Index of arm tip on return

  /// The 4 Inner Start/End Gates (circled Malai cells with X next to center house):
  /// Player 0 (North / Red)   = (5, 7)
  /// Player 1 (East / Blue)    = (7, 9)
  /// Player 2 (South / Green)  = (9, 7)
  /// Player 3 (West / Purple)  = (7, 5)
  static const List<BoardCoordinate> startGates = [
    BoardCoordinate(5, 7),
    BoardCoordinate(7, 9),
    BoardCoordinate(9, 7),
    BoardCoordinate(7, 5),
  ];

  /// Arm tips for each of the 4 quadrants:
  static const List<BoardCoordinate> armTips = [
    BoardCoordinate(0, 7),  // North Tip
    BoardCoordinate(7, 14), // East Tip
    BoardCoordinate(14, 7), // South Tip
    BoardCoordinate(7, 0),  // West Tip
  ];

  /// 56-cell Clockwise outer perimeter track (North -> East -> South -> West -> North).
  /// Every consecutive step has Manhattan distance = 1. Zero diagonal hops.
  static const List<BoardCoordinate> outerTrack = [
    // 0: North Tip (Malai)
    BoardCoordinate(0, 7),
    // 1-6: North arm right edge going down
    BoardCoordinate(0, 8),
    BoardCoordinate(1, 8),
    BoardCoordinate(2, 8),
    BoardCoordinate(3, 8),
    BoardCoordinate(4, 8),
    BoardCoordinate(5, 8),
    // 7: Top-Right Junction (Malai)
    BoardCoordinate(5, 9),
    // 8-13: East arm top edge going right
    BoardCoordinate(6, 9),
    BoardCoordinate(6, 10),
    BoardCoordinate(6, 11),
    BoardCoordinate(6, 12),
    BoardCoordinate(6, 13),
    BoardCoordinate(6, 14),
    // 14: East Tip (Malai)
    BoardCoordinate(7, 14),
    // 15-20: East arm bottom edge going left
    BoardCoordinate(8, 14),
    BoardCoordinate(8, 13),
    BoardCoordinate(8, 12),
    BoardCoordinate(8, 11),
    BoardCoordinate(8, 10),
    BoardCoordinate(8, 9),
    // 21: Bottom-Right Junction (Malai)
    BoardCoordinate(9, 9),
    // 22-27: South arm right edge going down
    BoardCoordinate(9, 8),
    BoardCoordinate(10, 8),
    BoardCoordinate(11, 8),
    BoardCoordinate(12, 8),
    BoardCoordinate(13, 8),
    BoardCoordinate(14, 8),
    // 28: South Tip (Malai)
    BoardCoordinate(14, 7),
    // 29-34: South arm left edge going up
    BoardCoordinate(14, 6),
    BoardCoordinate(13, 6),
    BoardCoordinate(12, 6),
    BoardCoordinate(11, 6),
    BoardCoordinate(10, 6),
    BoardCoordinate(9, 6),
    // 35: Bottom-Left Junction (Malai)
    BoardCoordinate(9, 5),
    // 36-41: West arm bottom edge going left
    BoardCoordinate(8, 5),
    BoardCoordinate(8, 4),
    BoardCoordinate(8, 3),
    BoardCoordinate(8, 2),
    BoardCoordinate(8, 1),
    BoardCoordinate(8, 0),
    // 42: West Tip (Malai)
    BoardCoordinate(7, 0),
    // 43-48: West arm top edge going right
    BoardCoordinate(6, 0),
    BoardCoordinate(6, 1),
    BoardCoordinate(6, 2),
    BoardCoordinate(6, 3),
    BoardCoordinate(6, 4),
    BoardCoordinate(6, 5),
    // 49: Top-Left Junction (Malai)
    BoardCoordinate(5, 5),
    // 50-55: North arm left edge going up
    BoardCoordinate(5, 6),
    BoardCoordinate(4, 6),
    BoardCoordinate(3, 6),
    BoardCoordinate(2, 6),
    BoardCoordinate(1, 6),
    BoardCoordinate(0, 6),
  ];

  /// The full 67-cell closed-loop coordinate path for each player index 0..3:
  /// Starts at inner gate (index 0), climbs outward to tip (indices 1..5),
  /// loops clockwise 56 cells (indices 6..61), returns to inner gate (indices 62..66).
  static final List<List<BoardCoordinate>> playerFullPaths = [
    _generatePlayerPath(0), // Player 0 (North / Red)
    _generatePlayerPath(1), // Player 1 (East / Blue)
    _generatePlayerPath(2), // Player 2 (South / Green)
    _generatePlayerPath(3), // Player 3 (West / Purple)
  ];

  static List<BoardCoordinate> _generatePlayerPath(int armIndex) {
    final path = <BoardCoordinate>[];

    // Index 0: Start Gate
    path.add(startGates[armIndex]);

    // Indices 1..5: Outward runway to arm tip
    switch (armIndex) {
      case 0: // North: (5,7) up to (0,7)
        path.addAll([
          const BoardCoordinate(4, 7),
          const BoardCoordinate(3, 7),
          const BoardCoordinate(2, 7),
          const BoardCoordinate(1, 7),
          const BoardCoordinate(0, 7),
        ]);
        break;
      case 1: // East: (7,9) right to (7,14)
        path.addAll([
          const BoardCoordinate(7, 10),
          const BoardCoordinate(7, 11),
          const BoardCoordinate(7, 12),
          const BoardCoordinate(7, 13),
          const BoardCoordinate(7, 14),
        ]);
        break;
      case 2: // South: (9,7) down to (14,7)
        path.addAll([
          const BoardCoordinate(10, 7),
          const BoardCoordinate(11, 7),
          const BoardCoordinate(12, 7),
          const BoardCoordinate(13, 7),
          const BoardCoordinate(14, 7),
        ]);
        break;
      case 3: // West: (7,5) left to (7,0)
        path.addAll([
          const BoardCoordinate(7, 4),
          const BoardCoordinate(7, 3),
          const BoardCoordinate(7, 2),
          const BoardCoordinate(7, 1),
          const BoardCoordinate(7, 0),
        ]);
        break;
    }

    // Indices 6..61: 56 steps clockwise around outer track, returning to arm tip
    final int tipOuterIndex = armIndex * 14;
    for (int s = 1; s <= 56; s++) {
      path.add(outerTrack[(tipOuterIndex + s) % outerLength]);
    }

    // Indices 62..66: Inward return runway to start/end gate
    switch (armIndex) {
      case 0: // North: (0,7) down to (5,7)
        path.addAll([
          const BoardCoordinate(1, 7),
          const BoardCoordinate(2, 7),
          const BoardCoordinate(3, 7),
          const BoardCoordinate(4, 7),
          const BoardCoordinate(5, 7),
        ]);
        break;
      case 1: // East: (7,14) left to (7,9)
        path.addAll([
          const BoardCoordinate(7, 13),
          const BoardCoordinate(7, 12),
          const BoardCoordinate(7, 11),
          const BoardCoordinate(7, 10),
          const BoardCoordinate(7, 9),
        ]);
        break;
      case 2: // South: (14,7) up to (9,7)
        path.addAll([
          const BoardCoordinate(13, 7),
          const BoardCoordinate(12, 7),
          const BoardCoordinate(11, 7),
          const BoardCoordinate(10, 7),
          const BoardCoordinate(9, 7),
        ]);
        break;
      case 3: // West: (7,0) right to (7,5)
        path.addAll([
          const BoardCoordinate(7, 1),
          const BoardCoordinate(7, 2),
          const BoardCoordinate(7, 3),
          const BoardCoordinate(7, 4),
          const BoardCoordinate(7, 5),
        ]);
        break;
    }

    return List.unmodifiable(path);
  }

  /// All safe cross cells (Malai) + center house
  static final Set<BoardCoordinate> malaiCells = {
    // 4 Arm inner gates (the circled start/end points!)
    const BoardCoordinate(5, 7),
    const BoardCoordinate(7, 9),
    const BoardCoordinate(9, 7),
    const BoardCoordinate(7, 5),
    // 4 Corner Junctions
    const BoardCoordinate(5, 5),
    const BoardCoordinate(5, 9),
    const BoardCoordinate(9, 9),
    const BoardCoordinate(9, 5),
    // 4 Arm tips
    const BoardCoordinate(0, 7),
    const BoardCoordinate(7, 14),
    const BoardCoordinate(14, 7),
    const BoardCoordinate(7, 0),
    // Center house
    const BoardCoordinate(6, 6),
    const BoardCoordinate(6, 8),
    const BoardCoordinate(7, 7),
    const BoardCoordinate(8, 6),
    const BoardCoordinate(8, 8),
  };

  /// Legacy start indices for compatibility with external references
  static const List<int> startOuterIndices = [0, 14, 28, 42];

  /// Inner runway paths leading into center/start gates
  static final List<List<BoardCoordinate>> innerPaths = [
    [
      const BoardCoordinate(1, 7),
      const BoardCoordinate(2, 7),
      const BoardCoordinate(3, 7),
      const BoardCoordinate(4, 7),
      const BoardCoordinate(5, 7),
    ],
    [
      const BoardCoordinate(7, 13),
      const BoardCoordinate(7, 12),
      const BoardCoordinate(7, 11),
      const BoardCoordinate(7, 10),
      const BoardCoordinate(7, 9),
    ],
    [
      const BoardCoordinate(13, 7),
      const BoardCoordinate(12, 7),
      const BoardCoordinate(11, 7),
      const BoardCoordinate(10, 7),
      const BoardCoordinate(9, 7),
    ],
    [
      const BoardCoordinate(7, 1),
      const BoardCoordinate(7, 2),
      const BoardCoordinate(7, 3),
      const BoardCoordinate(7, 4),
      const BoardCoordinate(7, 5),
    ],
  ];

  static bool isMalai(BoardCoordinate coordinate) {
    return malaiCells.contains(coordinate);
  }

  static BoardCoordinate coordinateAt(int outerIndex) {
    return outerTrack[outerIndex % outerLength];
  }

  static int? outerIndexAt(BoardCoordinate coordinate) {
    for (var i = 0; i < outerTrack.length; i++) {
      if (outerTrack[i] == coordinate) return i;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// Dice
// ---------------------------------------------------------------------------

class DiceRoll {
  final int die1;
  final int die2;
  final int value;

  DiceRoll(this.die1, this.die2) : value = _computeValue(die1, die2);

  bool get grantsExtra =>
      value == 1 || value == 5 || value == 6 || value == 12;

  static int _computeValue(int a, int b) {
    if (a == 0 && b == 0) return 12;
    if ((a == 0 && b == 1) || (a == 1 && b == 0)) return 1;
    if ((a == 0 && b == 2) ||
        (a == 2 && b == 0) ||
        (a == 1 && b == 1)) {
      return 2;
    }
    if ((a == 0 && b == 3) ||
        (a == 3 && b == 0) ||
        (a == 1 && b == 2) ||
        (a == 2 && b == 1)) {
      return 3;
    }
    if ((a == 1 && b == 3) ||
        (a == 3 && b == 1) ||
        (a == 2 && b == 2)) {
      return 4;
    }
    if ((a == 2 && b == 3) || (a == 3 && b == 2)) return 5;
    if (a == 3 && b == 3) return 6;
    throw ArgumentError('Invalid dice values: $a, $b');
  }

  @override
  String toString() => 'DiceRoll($die1, $die2) -> $value';
}

class Dice {
  final Random _random;

  Dice({Random? random}) : _random = random ?? Random();

  DiceRoll roll() {
    final a = _random.nextInt(4);
    final b = _random.nextInt(4);
    return DiceRoll(a, b);
  }
}

// ---------------------------------------------------------------------------
// Pieces and Players
// ---------------------------------------------------------------------------

enum PieceState { home, outer, inner, finished }

class Piece {
  final int id;
  final Player owner;

  PieceState _state = PieceState.home;
  int _pathStep = 0; // 0 to 66 along owner's full closed-loop path

  Piece(this.id, this.owner);

  PieceState get state => _state;
  int get pathStep => _pathStep;
  int get outerSteps => _pathStep; // compatibility alias
  int get innerIndex => _pathStep >= 61 ? _pathStep - 61 : 0; // compatibility alias

  int get outerIndex {
    if (_state != PieceState.outer && _state != PieceState.inner) {
      throw StateError('Piece is not on active board track');
    }
    final coord = coordinate;
    if (coord != null) {
      final idx = Board.outerIndexAt(coord);
      if (idx != null) return idx;
    }
    return (owner.startOuterIndex + _pathStep) % Board.outerLength;
  }

  /// True when the piece has reached its arm tip gate to enter return runway
  bool get atGate => _state == PieceState.outer && _pathStep == Board.stepsToHomeEntrance;

  bool get hasCompletedLoop => _pathStep >= Board.stepsToHomeEntrance;

  BoardCoordinate? get coordinate {
    switch (_state) {
      case PieceState.home:
        return null;
      case PieceState.finished:
        return owner.fullPath[66]; // Exact start/end gate!
      case PieceState.outer:
      case PieceState.inner:
        final clamped = _pathStep.clamp(0, 66);
        return owner.fullPath[clamped];
    }
  }

  void _deploy() {
    _state = PieceState.outer;
    _pathStep = 0; // lands on start gate (5, 7)
  }

  void _advanceTo(int step) {
    _pathStep = step;
    if (_pathStep >= 66) {
      _pathStep = 66;
      _state = PieceState.finished;
    } else if (_pathStep >= 61) {
      _state = PieceState.inner;
    } else {
      _state = PieceState.outer;
    }
  }


  void _finish() {
    _state = PieceState.finished;
    _pathStep = 66;
  }

  void sendHome() {
    _state = PieceState.home;
    _pathStep = 0;
  }

  @override
  String toString() => 'Piece($id, player=${owner.id}, step=$_pathStep, state=$_state)';
}

class TeamState {
  final int teamId;
  final int armIndex;
  bool hasVettu = false;
  late final Player captain;
  late final List<Piece> pieces;

  TeamState(this.teamId, this.armIndex);

  bool get allFinished =>
      pieces.every((piece) => piece.state == PieceState.finished);

  @override
  String toString() =>
      'TeamState($teamId, arm=$armIndex, hasVettu=$hasVettu, coins=${pieces.length})';
}

class Player {
  final int id;
  final int teamId;
  final int armIndex;
  final int startOuterIndex;
  final List<BoardCoordinate> innerPath;
  final List<BoardCoordinate> fullPath;
  late final TeamState team;

  Player(
    this.id,
    this.teamId,
    this.armIndex, {
    int coinsPerPlayer = 4,
    TeamState? team,
  })  : startOuterIndex = Board.startOuterIndices[armIndex % 4],
        innerPath = Board.innerPaths[armIndex % 4],
        fullPath = Board.playerFullPaths[armIndex % 4] {
    if (team != null) {
      this.team = team;
    } else {
      final ownTeam = TeamState(teamId, armIndex)..captain = this;
      ownTeam.pieces =
          List.generate(coinsPerPlayer, (index) => Piece(index, this));
      this.team = ownTeam;
    }
  }

  bool get hasVettu => team.hasVettu;
  set hasVettu(bool value) => team.hasVettu = value;

  List<Piece> get pieces => team.pieces;

  BoardCoordinate get startGateCoordinate => fullPath[0];
  BoardCoordinate get endGateCoordinate => fullPath[66];

  bool get allFinished => team.allFinished;

  @override
  String toString() => 'Player($id, team=$teamId, hasVettu=$hasVettu)';
}

// ---------------------------------------------------------------------------
// Moves
// ---------------------------------------------------------------------------

enum MoveKind { deploy, outerMove, enterInner, innerMove, finish }

class Move {
  final int playerId;
  final int pieceId;
  final MoveKind kind;
  final int targetIndex;
  final int rollValue;

  const Move({
    required this.playerId,
    required this.pieceId,
    required this.kind,
    required this.targetIndex,
    this.rollValue = 0,
  });

  @override
  bool operator ==(Object other) {
    return other is Move &&
        other.playerId == playerId &&
        other.pieceId == pieceId &&
        other.kind == kind &&
        other.targetIndex == targetIndex &&
        other.rollValue == rollValue;
  }

  @override
  int get hashCode =>
      Object.hash(playerId, pieceId, kind, targetIndex, rollValue);

  @override
  String toString() =>
      'Move(player=$playerId, piece=$pieceId, $kind, target=$targetIndex, roll=$rollValue)';
}

// ---------------------------------------------------------------------------
// Turn Result
// ---------------------------------------------------------------------------

class TurnResult {
  final DiceRoll roll;
  final Move? move;
  final List<Piece> cutPieces;
  final bool extraRollGranted;
  final bool turnEnded;
  final int? winningTeamId;

  const TurnResult({
    required this.roll,
    this.move,
    required this.cutPieces,
    required this.extraRollGranted,
    required this.turnEnded,
    this.winningTeamId,
  });
}

// ---------------------------------------------------------------------------
// Game Engine
// ---------------------------------------------------------------------------

class DaayakattaiGame {
  final GameMode mode;
  final int coinsPerPlayer;
  int get coinsPerTeam => coinsPerPlayer;
  final Dice _dice;
  late final List<TeamState> _teams;
  late final List<Player> _players;
  final List<DiceRoll> _pendingRolls = [];
  int _currentPlayerIndex = 0;
  int? _winningTeamId;

  /// Ordered list of player IDs in order of completion (1st, 2nd, 3rd, ...).
  final List<int> finishedRankings = [];

  // Rolling phase state
  bool _rollingPhase = true;

  DaayakattaiGame({
    this.mode = GameMode.fourPlayerTeams,
    int coinsPerPlayer = 4,
    int? coinsPerTeam,
    Random? random,
  })  : coinsPerPlayer = (coinsPerTeam ?? coinsPerPlayer).clamp(4, 6),
        _dice = Dice(random: random) {
    final coins = this.coinsPerPlayer;
    final teamArms = mode.teamArms;
    _teams = List.generate(
      mode.teamCount,
      (teamId) => TeamState(teamId, teamArms[teamId]),
    );
    _players = [];
    for (int id = 0; id < mode.playerCount; id++) {
      final teamId = id % mode.teamCount;
      final team = _teams[teamId];
      final player = Player(
        id,
        teamId,
        team.armIndex,
        coinsPerPlayer: coins,
        team: team,
      );
      if (id < mode.teamCount) {
        team.captain = player;
        team.pieces = List.generate(coins, (index) => Piece(index, player));
      }
      _players.add(player);
    }
  }

  // -------------------------------------------------------------------------
  // Public state getters
  // -------------------------------------------------------------------------

  bool _extraRollGranted = false;
  bool get extraRollGranted => _extraRollGranted;

  bool get casualDeployMode => false;

  List<TeamState> get teams => List.unmodifiable(_teams);
  List<Player> get players => List.unmodifiable(_players);
  int get currentPlayerIndex => _currentPlayerIndex;
  Player get currentPlayer => _players[_currentPlayerIndex];
  bool get isGameOver => _winningTeamId != null;
  int? get winningTeamId => _winningTeamId;

  // Rolling phase controls
  bool get needsRoll => _rollingPhase && !isGameOver;
  bool get hasPendingRolls => _pendingRolls.isNotEmpty;
  DiceRoll? get currentRoll =>
      _pendingRolls.isEmpty ? null : _pendingRolls.first;
  List<DiceRoll> get pendingRolls => List.unmodifiable(_pendingRolls);

  // Debug helper method for unit testing
  void debugSetupPiece(int playerId, int pieceId, PieceState state,
      {int outerSteps = 0, int innerIndex = 0, int? pathStep}) {
    final player = _players[playerId];
    final piece = player.pieces[pieceId];
    piece._state = state;
    if (pathStep != null) {
      piece._pathStep = pathStep;
    } else if (state == PieceState.inner) {
      piece._pathStep = 61 + (innerIndex > 0 ? innerIndex : outerSteps);
    } else if (state == PieceState.finished) {
      piece._pathStep = 66;
    } else {
      piece._pathStep = outerSteps;
    }
  }

  void debugSetupGameState({
    int? currentPlayerIndex,
    bool? rollingPhase,
    List<int>? customRolls,
  }) {
    if (currentPlayerIndex != null) {
      _currentPlayerIndex = currentPlayerIndex;
    }
    if (rollingPhase != null) {
      _rollingPhase = rollingPhase;
    }
    if (customRolls != null) {
      _pendingRolls.clear();
      for (final val in customRolls) {
        debugAddPendingRoll(val);
      }
    }
  }

  void debugAddPendingRoll(int value) {
    switch (value) {
      case 1:
        _pendingRolls.add(DiceRoll(0, 1));
        break;
      case 2:
        _pendingRolls.add(DiceRoll(1, 1));
        break;
      case 3:
        _pendingRolls.add(DiceRoll(1, 2));
        break;
      case 4:
        _pendingRolls.add(DiceRoll(2, 2));
        break;
      case 5:
        _pendingRolls.add(DiceRoll(2, 3));
        break;
      case 6:
        _pendingRolls.add(DiceRoll(3, 3));
        break;
      case 12:
        _pendingRolls.add(DiceRoll(0, 0));
        break;
      default:
        _pendingRolls.add(DiceRoll(1, 1));
    }
    _rollingPhase = false;
  }

  void debugSetNeedsRoll(bool value) {
    _rollingPhase = value;
  }

  bool canLandOn(BoardCoordinate coord, Player mover) {
    return _canLandOn(coord, mover);
  }

  // -------------------------------------------------------------------------
  // Turn controls
  // -------------------------------------------------------------------------

  DiceRoll rollDice() {
    if (isGameOver) throw StateError('Game is over');
    if (!needsRoll) throw StateError('Rolling phase is over. Please make moves.');

    _extraRollGranted = false;
    final roll = _dice.roll();
    _pendingRolls.add(roll);
    _rollingPhase = roll.grantsExtra;
    return roll;
  }

  TurnResult skipCurrentRoll() {
    if (isGameOver) throw StateError('Game is over');
    if (_pendingRolls.isEmpty) throw StateError('No pending roll to skip');

    final roll = _pendingRolls.removeAt(0);

    final turnEnded = _pendingRolls.isEmpty;
    if (turnEnded && !isGameOver) {
      _advanceToNextPlayer();
    }

    return TurnResult(
      roll: roll,
      cutPieces: const [],
      extraRollGranted: false,
      turnEnded: turnEnded,
      winningTeamId: _winningTeamId,
    );
  }

  List<Move> getLegalMoves({int? specificRollValue}) {
    if (isGameOver || _pendingRolls.isEmpty) return const [];
    final player = currentPlayer;
    final moves = <Move>[];

    if (specificRollValue != null) {
      for (final piece in player.pieces) {
        moves.addAll(_legalMovesForPiece(player, piece, specificRollValue));
      }
      return moves;
    }

    final distinctValues = _pendingRolls.map((r) => r.value).toSet();
    for (final rollValue in distinctValues) {
      for (final piece in player.pieces) {
        moves.addAll(_legalMovesForPiece(player, piece, rollValue));
      }
    }
    return moves;
  }

  List<Move> _legalMovesForPiece(
      Player player, Piece piece, int rollValue) {
    final moves = <Move>[];

    switch (piece.state) {
      case PieceState.home:
        final bool canDeploy = (rollValue == 1 || casualDeployMode);
        if (canDeploy) {
          final targetCoord = player.fullPath[0]; // Circled inner start gate!
          if (_canLandOn(targetCoord, player)) {
            moves.add(Move(
              playerId: player.id,
              pieceId: piece.id,
              kind: MoveKind.deploy,
              targetIndex: 0,
              rollValue: rollValue,
            ));
          }
        }
        break;

      case PieceState.outer:
      case PieceState.inner:
        int targetStep = piece.pathStep + rollValue;

        // Vettu check when approaching/reaching arm tip on return leg:
        if (piece.pathStep <= 61 && targetStep > 61) {
          if (player.hasVettu) {
            // Unlocked! Can advance along return runway towards start/end gate:
            if (targetStep <= 66) {
              final targetCoord = player.fullPath[targetStep];
              if (_canLandOn(targetCoord, player)) {
                moves.add(Move(
                  playerId: player.id,
                  pieceId: piece.id,
                  kind: targetStep == 66 ? MoveKind.finish : MoveKind.innerMove,
                  targetIndex: targetStep,
                  rollValue: rollValue,
                ));
              }
            }
          } else {
            // Locked without Vettu: Must continue on outer perimeter for another 56-step lap!
            final int outerOffset = (targetStep - 5) % 56;
            final int loopStep = 5 + outerOffset;
            final targetCoord = player.fullPath[loopStep];
            if (_canLandOn(targetCoord, player)) {
              moves.add(Move(
                playerId: player.id,
                pieceId: piece.id,
                kind: MoveKind.outerMove,
                targetIndex: loopStep,
                rollValue: rollValue,
              ));
            }
          }
        } else if (targetStep <= 66) {
          final targetCoord = player.fullPath[targetStep];
          if (_canLandOn(targetCoord, player)) {
            MoveKind kind = MoveKind.outerMove;
            if (targetStep == 66) {
              kind = MoveKind.finish;
            } else if (targetStep > 61) {
              kind = MoveKind.innerMove;
            }
            moves.add(Move(
              playerId: player.id,
              pieceId: piece.id,
              kind: kind,
              targetIndex: targetStep,
              rollValue: rollValue,
            ));
          }
        }
        break;

      case PieceState.finished:
        break;
    }

    return moves;
  }

  bool _canLandOn(BoardCoordinate coord, Player mover) {
    if (coord == const BoardCoordinate(7, 7)) return true;
    if (Board.isMalai(coord)) return true;

    int opponentPiecesCount = 0;
    int teammatePiecesCount = 0;

    for (final team in _teams) {
      for (final piece in team.pieces) {
        if (piece.coordinate == coord) {
          if (team.teamId == mover.teamId) {
            teammatePiecesCount++;
          } else {
            opponentPiecesCount++;
          }
        }
      }
    }

    // Friendly Jodu (pair defense): Up to 2 friendly pieces can stack to form a pair.
    // Landing a 3rd friendly piece on the same cell is prohibited.
    if (teammatePiecesCount >= 2) return false;

    // Opponent Jodu defense: A single piece cannot land on or capture an enemy pair.
    if (opponentPiecesCount >= 2) return false;

    return true;
  }

  List<BoardCoordinate> getMovePath(Move move, Piece piece, int rollValue) {
    final player = _players[move.playerId];
    final path = <BoardCoordinate>[];

    if (move.kind == MoveKind.deploy) {
      path.add(player.fullPath[0]);
      return path;
    }

    final startStep = piece.pathStep;
    final endStep = move.targetIndex;

    if (endStep > startStep) {
      for (int s = startStep + 1; s <= endStep; s++) {
        path.add(player.fullPath[s]);
      }
    } else {
      // Looping outer track when no Vettu
      for (int s = 1; s <= rollValue; s++) {
        final step = startStep + s;
        final actual = step > 61 ? 5 + (step - 5) % 56 : step;
        path.add(player.fullPath[actual]);
      }
    }

    return path;
  }

  TurnResult applyMove(Move move, {int? consumedRollValue}) {
    if (isGameOver) throw StateError('Game is over');
    if (_pendingRolls.isEmpty) throw StateError('No pending roll');
    if (!_isLegal(move)) throw ArgumentError('Illegal move: $move');

    DiceRoll? rollToConsume;
    if (consumedRollValue != null) {
      final index = _pendingRolls.indexWhere((r) => r.value == consumedRollValue);
      if (index == -1) throw ArgumentError('No pending roll with value $consumedRollValue');
      rollToConsume = _pendingRolls.removeAt(index);
    } else if (move.rollValue > 0) {
      final index = _pendingRolls.indexWhere((r) => r.value == move.rollValue);
      if (index == -1) throw ArgumentError('No pending roll with value ${move.rollValue}');
      rollToConsume = _pendingRolls.removeAt(index);
    } else {
      rollToConsume = _pendingRolls.removeAt(0);
    }

    final player = _players[move.playerId];
    final piece = player.pieces[move.pieceId];
    final cutPieces = <Piece>[];

    switch (move.kind) {
      case MoveKind.deploy:
        piece._deploy();
        break;
      case MoveKind.outerMove:
      case MoveKind.enterInner:
      case MoveKind.innerMove:
        piece._advanceTo(move.targetIndex);
        break;
      case MoveKind.finish:
        piece._finish();
        break;
    }

    // Capture on active board squares
    final landingCoord = piece.coordinate;
    if (landingCoord != null && !Board.isMalai(landingCoord)) {
      for (final otherTeam in _teams) {
        if (otherTeam.teamId == player.teamId) continue;
        for (final otherPiece in otherTeam.pieces) {
          if (otherPiece.state != PieceState.home &&
              otherPiece.state != PieceState.finished &&
              otherPiece.coordinate == landingCoord) {
            otherPiece.sendHome();
            cutPieces.add(otherPiece);
          }
        }
      }
      if (cutPieces.isNotEmpty) {
        player.hasVettu = true;
      }
    }

    // Multi-stage ranking update
    if (player.allFinished && !finishedRankings.contains(player.id)) {
      finishedRankings.add(player.id);
    }

    _winningTeamId = _checkWinner();

    if (isGameOver) {
      _pendingRolls.clear();
      return TurnResult(
        roll: rollToConsume,
        move: move,
        cutPieces: cutPieces,
        extraRollGranted: false,
        turnEnded: true,
        winningTeamId: _winningTeamId,
      );
    }

    // A ranked player has no pieces left to move. Discard their remaining
    // bank immediately rather than displaying another roll/pass for them.
    if (player.allFinished) {
      _pendingRolls.clear();
      _advanceToNextPlayer();
      return TurnResult(
        roll: rollToConsume,
        move: move,
        cutPieces: cutPieces,
        extraRollGranted: false,
        turnEnded: true,
        winningTeamId: _winningTeamId,
      );
    }

    final extraRollGranted = cutPieces.isNotEmpty;
    _extraRollGranted = extraRollGranted;

    if (extraRollGranted) {
      _rollingPhase = true;
    }

    final turnEnded = _pendingRolls.isEmpty && !extraRollGranted;
    if (turnEnded) {
      _advanceToNextPlayer();
    }

    return TurnResult(
      roll: rollToConsume,
      move: move,
      cutPieces: cutPieces,
      extraRollGranted: extraRollGranted,
      turnEnded: turnEnded,
      winningTeamId: _winningTeamId,
    );
  }

  // -------------------------------------------------------------------------
  // Internal helpers
  // -------------------------------------------------------------------------

  bool _isLegal(Move move) {
    if (move.playerId != currentPlayer.id) return false;
    return getLegalMoves().contains(move);
  }

  int? _checkWinner() {
    final activePlayers = _players.where((p) => !p.allFinished).toList();

    // Teams win together. The first individual finisher can belong to the
    // losing team, so individual rankings must never choose a team winner.
    if (mode.isTeamMode) {
      for (final team in _teams) {
        if (team.allFinished) return team.teamId;
      }
      return null;
    }

    // Individual play continues until the remaining player is ranked last.
    if (activePlayers.length <= 1) {
      if (activePlayers.length == 1 && !finishedRankings.contains(activePlayers.first.id)) {
        finishedRankings.add(activePlayers.first.id);
      }
      return finishedRankings.isNotEmpty ? _players[finishedRankings.first].teamId : 0;
    }

    return null;
  }

  void _advanceToNextPlayer() {
    if (isGameOver) return;

    _extraRollGranted = false;
    _rollingPhase = true;

    do {
      _currentPlayerIndex = (_currentPlayerIndex + 1) % _players.length;
    } while (_players[_currentPlayerIndex].allFinished && !isGameOver);
  }
}