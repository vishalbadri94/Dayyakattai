import 'package:flutter/material.dart';
import '../agora_video_header.dart';
import '../daayakattai_engine.dart';
import '../daayakattai_board.dart';
import '../services/daayakattai_storage_service.dart';
import 'family_invitations_screen.dart';

class GameSetupScreen extends StatefulWidget {
  const GameSetupScreen({super.key, this.initialPlayStyle = 0});
  final int initialPlayStyle;

  @override
  State<GameSetupScreen> createState() => _GameSetupScreenState();
}

class _GameSetupScreenState extends State<GameSetupScreen> {
  static const Color _gold = Color(0xFFD8BB83);
  static const Color _darkRed = Color(0xFF0C211C);

  List<FamilyGroup> _groups = [
    FamilyGroup(
      id: 'g1',
      name: 'Badri Family Household / குடும்பம்',
      memberIds: ['p1', 'p2', 'p3', 'p4'],
    ),
  ];
  List<PlayerProfile> _allProfiles = [
    PlayerProfile(
        id: 'p1',
        name: 'Grandpa (தாத்தா)',
        colorHex: '0xFFC62828',
        avatarKey: '👴'),
    PlayerProfile(
        id: 'p2',
        name: 'Auntie Vijay (பாட்டி)',
        colorHex: '0xFF1565C0',
        avatarKey: '👵'),
    PlayerProfile(
        id: 'p3',
        name: 'Cousin Sridhar (அப்பா)',
        colorHex: '0xFF2E7D32',
        avatarKey: '👨'),
    PlayerProfile(
        id: 'p4',
        name: 'Amma (அம்மா)',
        colorHex: '0xFF7B1FA2',
        avatarKey: '👩'),
  ];

  FamilyGroup? _selectedGroup;
  GameMode _selectedMode = GameMode.fourPlayer;
  int _selectedCoins = 4;
  int _playStyle = 0;
  int _npcDifficulty = 1; // 0=easy, 1=medium, 2=hard
  final Map<int, PlayerProfile?> _seatAssignments = {};

  @override
  void initState() {
    super.initState();
    _playStyle = widget.initialPlayStyle;
    _selectedGroup = _groups.first;
    _resetSeatAssignments();
    _loadData();
  }

  Future<void> _loadData() async {
    final groups = await DaayakattaiStorageService.getFamilyGroups();
    final profiles = await DaayakattaiStorageService.getProfiles();
    if (!mounted) return;
    setState(() {
      if (groups.isNotEmpty) _groups = groups;
      if (profiles.isNotEmpty) _allProfiles = profiles;
      _selectedGroup = _groups.first;
      _resetSeatAssignments();
    });
  }

  int _getRequiredPlayerCount(GameMode mode) => mode.playerCount;

  void _resetSeatAssignments() {
    _seatAssignments.clear();
    final requiredCount = _getRequiredPlayerCount(_selectedMode);

    if (_selectedGroup != null) {
      final members = _selectedGroup!.memberIds
          .map((id) => _allProfiles.firstWhere(
                (p) => p.id == id,
                orElse: () => PlayerProfile(
                    id: '', name: '', colorHex: '', avatarKey: ''),
              ))
          .where((p) => p.id.isNotEmpty)
          .toList();

      for (int i = 0; i < requiredCount; i++) {
        if (i < members.length) {
          _seatAssignments[i] = members[i];
        } else {
          _seatAssignments[i] = null;
        }
      }
    }
  }

  void _launchGame({
    required GameMode mode,
    required int coins,
    required List<PlayerProfile> profiles,
    String? channelName,
    List<int> npcPlayerIndices = const [],
    int npcDifficulty = 1,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => _GamePlayScreen(
          mode: mode,
          coins: coins,
          profiles: profiles,
          channelName: channelName ?? 'local-game',
          npcPlayerIndices: npcPlayerIndices,
          npcDifficulty: npcDifficulty,
        ),
      ),
    );
  }

  void _startQuickMatch() {
    final requiredCount = _selectedMode.playerCount;
    final quickProfiles = _allProfiles.take(requiredCount).toList();
    while (quickProfiles.length < requiredCount) {
      final i = quickProfiles.length;
      quickProfiles.add(PlayerProfile(
        id: 'quick-$i',
        name: 'Player ${i + 1}',
        colorHex: '0xFFD4AF37',
        avatarKey: '👤',
      ));
    }
    _launchGame(
        mode: _selectedMode,
        coins: _selectedCoins,
        profiles: quickProfiles);
  }

  void _startNpcMatch() {
    final requiredCount = _selectedMode.playerCount;
    final humanProfile = _allProfiles.isNotEmpty
        ? _allProfiles.first
        : PlayerProfile(
            id: 'p0',
            name: 'You / நீ',
            colorHex: '0xFFC62828',
            avatarKey: '👤');

    const npcTemplates = [
      ('NPC Ramu (ராமு)', '0xFF1565C0'),
      ('NPC Lakshmi (லக்ஷ்மி)', '0xFF2E7D32'),
      ('NPC Kumar (குமார்)', '0xFF7B1FA2'),
      ('NPC Meena (மீனா)', '0xFFC62828'),
      ('NPC Ravi (ரவி)', '0xFF1565C0'),
      ('NPC Priya (பிரியா)', '0xFF2E7D32'),
      ('NPC Karthik (கார்த்திக்)', '0xFF7B1FA2'),
      ('NPC Devi (தேவி)', '0xFFC62828'),
      ('NPC Arjun (அர்ஜுன்)', '0xFF1565C0'),
      ('NPC Kavitha (கவிதா)', '0xFF2E7D32'),
      ('NPC Vikram (விக்ரம்)', '0xFF7B1FA2'),
    ];

    final profiles = <PlayerProfile>[humanProfile];
    final npcIndices = <int>[];
    for (int i = 1; i < requiredCount; i++) {
      final tmpl = npcTemplates[(i - 1) % npcTemplates.length];
      profiles.add(PlayerProfile(
        id: 'npc-$i',
        name: tmpl.$1,
        colorHex: tmpl.$2,
        avatarKey: '🤖',
      ));
      npcIndices.add(i);
    }

    _launchGame(
      mode: _selectedMode,
      coins: _selectedCoins,
      profiles: profiles,
      npcPlayerIndices: npcIndices,
      npcDifficulty: _npcDifficulty,
    );
  }

  void _startCustomMatch() {
    final requiredCount = _getRequiredPlayerCount(_selectedMode);
    final List<PlayerProfile> profiles = [];
    for (int i = 0; i < requiredCount; i++) {
      final p = _seatAssignments[i];
      if (p != null) {
        profiles.add(p);
      } else {
        profiles.add(PlayerProfile(
          id: 'player-$i',
          name: 'Player ${i + 1}',
          colorHex: '0xFF808080',
          avatarKey: '👤',
        ));
      }
    }
    _launchGame(mode: _selectedMode, coins: _selectedCoins, profiles: profiles);
  }

  void _shareGameLink() {
    Navigator.push(
        context,
        MaterialPageRoute<void>(
            builder: (_) => const FamilyInvitationsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final requiredCount = _getRequiredPlayerCount(_selectedMode);
    final difficultyLabels = [
      'எளிது / Easy',
      'நடுத்தரம் / Medium',
      'கடினம் / Hard'
    ];

    return Scaffold(
      backgroundColor: _darkRed,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF173C32), Color(0xFF102A23), Color(0xFF0C211C)],
          ),
        ),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool isWide = constraints.maxWidth >= 720;
              final double pad = isWide ? 24.0 : 16.0;

              final Widget content = SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: pad, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Make room for a good game.',
                        style: TextStyle(
                            fontFamily: 'Georgia',
                            fontSize: 32,
                            color: Color(0xFFF5EEDD),
                            height: 1.2)),
                    const SizedBox(height: 12),
                    const Text(
                        'எப்படி விளையாட விரும்புகிறீர்கள்? / How would you like to play?',
                        style: TextStyle(
                            fontSize: 18,
                            color: Color(0xFFB8C7BE),
                            height: 1.5)),
                    const SizedBox(height: 24),
                    const Text('காய்கள் / Coins per team (4 or 6)',
                        style:
                            TextStyle(fontSize: 18, color: Color(0xFFF5EEDD))),
                    const SizedBox(height: 8),
                    Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [4, 6]
                            .map((count) => ChoiceChip(
                                  key: ValueKey('piece-count-$count'),
                                  selected: _selectedCoins == count,
                                  onSelected: (_) =>
                                      setState(() => _selectedCoins = count),
                                  label: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 16),
                                      child: Text(
                                          '$count காய்கள் / $count coins',
                                          style:
                                              const TextStyle(fontSize: 18))),
                                  selectedColor: const Color(0xFF526A50),
                                ))
                            .toList()),
                    const SizedBox(height: 24),
                    Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: List.generate(4, (index) {
                          const labels = [
                            'நேரில் / Local',
                            'கணினி / Computer',
                            'இணையம் / Online',
                            'தனிப்பயன் / Custom'
                          ];
                          return ChoiceChip(
                            selected: _playStyle == index,
                            onSelected: (_) =>
                                setState(() => _playStyle = index),
                            label: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child: Text(labels[index],
                                    style: const TextStyle(fontSize: 18))),
                            selectedColor: const Color(0xFF526A50),
                            backgroundColor: const Color(0xFF214238),
                            side: BorderSide(
                                color: _playStyle == index
                                    ? _gold
                                    : const Color(0xFF456252)),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          );
                        })),
                    if (_playStyle != 2) ...[
                      const SizedBox(height: 24),
                      _buildPlayerAndTeamSelector(),
                    ],
                    const SizedBox(height: 24),
                    if (_playStyle == 0) ...[
                      // ==================== QUICK PLAY ====================
                      _buildMenuCard(
                        icon: Icons.play_arrow_rounded,
                        iconBg: true,
                        title: 'உடனடி ஆட்டம் / Quick Match',
                        subtitle:
                            '$requiredCount வீரர்கள் (${_selectedMode.formationLabel}) • $_selectedCoins காய்கள் / team',
                        buttonLabel: 'இப்போதே தொடங்கு • Play Now',
                        buttonIcon: Icons.bolt,
                        onButton: _startQuickMatch,
                        featured: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Wrap(
                            alignment: WrapAlignment.spaceAround,
                            runSpacing: 6,
                            spacing: 8,
                            children: List.generate(requiredCount, (i) {
                              final p = i < _allProfiles.length
                                  ? _allProfiles[i]
                                  : null;
                              final teamId = i % _selectedMode.teamCount;
                              final teamArm = _selectedMode.teamArms[teamId];
                              final teamDot = _teamSeatColor(teamArm);
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: teamDot,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    p != null
                                        ? '${p.avatarKey} ${p.name.split(' ').first}'
                                        : '👤 P${i + 1}',
                                    style: const TextStyle(
                                        color: Colors.white70, fontSize: 16),
                                  ),
                                ],
                              );
                            }),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_playStyle == 1) ...[
                      // ==================== PLAY VS NPC ====================
                      _buildMenuCard(
                        icon: Icons.smart_toy_outlined,
                        title: 'கணினியுடன் / Play vs Computer',
                        subtitle:
                            'தனியாக பயிற்சி செய்யுங்கள் • Practice solo against AI',
                        buttonLabel: 'NPC ஆட்டம் தொடங்கு • Start vs NPC',
                        buttonIcon: Icons.smart_toy,
                        onButton: _startNpcMatch,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('கடினம் / Difficulty:',
                                style: TextStyle(
                                    color: Colors.white60, fontSize: 16)),
                            const SizedBox(height: 8),
                            Row(
                              children: List.generate(3, (i) {
                                final isSelected = _npcDifficulty == i;
                                return Expanded(
                                  child: GestureDetector(
                                    onTap: () =>
                                        setState(() => _npcDifficulty = i),
                                    child: Container(
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 3),
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? _gold
                                            : const Color(0xFF214238),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSelected
                                              ? _gold
                                              : Colors.white24,
                                          width: 1.2,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        difficultyLabels[i],
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: isSelected
                                              ? const Color(0xFF102A23)
                                              : Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_playStyle == 2) ...[
                      // ==================== ONLINE MATCH ====================
                      _buildNavCard(
                        icon: Icons.wifi,
                        title: 'நிகழ்நிலை ஆட்டம் / Online Match',
                        subtitle:
                            'குடும்ப அழைப்புகள் • Prepare family invitations',
                        onTap: _shareGameLink,
                      ),
                      const SizedBox(height: 10),

                      // ==================== SHARE GAME LINK ====================
                      _buildNavCard(
                        icon: Icons.share,
                        title: 'விளையாட்டு இணைப்பு / Share Game Link',
                        subtitle:
                            'இணைப்பை நகலெடு அல்லது பகிர் • Copy or share through any app',
                        onTap: _shareGameLink,
                        accentColor: const Color(0xFF25D366),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (_playStyle == 3) ...[
                      // ==================== CUSTOM MATCH SECTION ====================
                      const Row(
                        children: [
                          Icon(Icons.tune_rounded, color: _gold, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'தனிப்பயன் ஆட்டம் / Custom Match',
                              style: TextStyle(
                                  color: _gold,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Seats
                      Text(
                        'வீரர்கள் / Seats ($requiredCount players • ${_selectedMode.formationLabel})',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 16),
                      ),
                      const SizedBox(height: 8),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: requiredCount,
                        itemBuilder: (context, index) {
                          final assigned = _seatAssignments[index];
                          final teamId = index % _selectedMode.teamCount;
                          final teamArm = _selectedMode.teamArms[teamId];
                          final seatColor = _teamSeatColor(teamArm);

                          final assignedIds = _seatAssignments.values
                              .where((p) => p != null)
                              .map((p) => p!.id)
                              .toSet();
                          final availableProfiles = _allProfiles
                              .where((p) =>
                                  !assignedIds.contains(p.id) ||
                                  p.id == assigned?.id)
                              .toList();

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF214238),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: seatColor.withValues(alpha: 0.65),
                                  width: 1.4),
                            ),
                            child: Row(
                              children: [
                                Container(
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                        color: seatColor,
                                        shape: BoxShape.circle)),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text('Player ${index + 1}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16)),
                                    if (_selectedMode.isTeamMode)
                                      Text(
                                        'அணி ${teamId + 1} / Team ${teamId + 1}',
                                        style: TextStyle(
                                          color: Color.lerp(
                                              seatColor, Colors.white, 0.60),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.centerRight,
                                    child: DropdownButtonHideUnderline(
                                      child: DropdownButton<PlayerProfile>(
                                        isExpanded: true,
                                        isDense: true,
                                        value: assigned,
                                        hint: const Text('Unassigned',
                                            style: TextStyle(
                                                color: Colors.white38,
                                                fontSize: 16)),
                                        dropdownColor: const Color(0xFF193B31),
                                        style: DefaultTextStyle.of(context)
                                            .style
                                            .copyWith(
                                                color: Colors.white,
                                                fontSize: 16),
                                        onChanged: (p) => setState(
                                            () => _seatAssignments[index] = p),
                                        items: availableProfiles.map((p) {
                                          return DropdownMenuItem<
                                              PlayerProfile>(
                                            value: p,
                                            child: Text(
                                                '${p.avatarKey}  ${p.name}',
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),

                      // Start Custom
                      SizedBox(
                        height: 64,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFD4AF37),
                            foregroundColor: const Color(0xFF102A23),
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                          ),
                          onPressed: _startCustomMatch,
                          child: const Text(
                            'ஆட்டத்தைத் தொடங்கு / Start Custom Match',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              );

              if (isWide) {
                return Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: content),
                );
              }
              return content;
            },
          ),
        ),
      ),
    );
  }

  Color _teamSeatColor(int armIndex) {
    const colors = [
      Color(0xFFC62828), // Red
      Color(0xFF1565C0), // Blue
      Color(0xFF2E7D32), // Green
      Color(0xFF7B1FA2), // Purple
    ];
    return colors[armIndex % colors.length];
  }

  Widget _buildPlayerAndTeamSelector() {
    final currentCount = _selectedMode.playerCount;
    final availableModes = GameModeX.modesForPlayerCount(currentCount);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'வீரர்கள் எண்ணிக்கை / Players',
          style: TextStyle(fontSize: 18, color: Color(0xFFF5EEDD)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: GameModeX.supportedPlayerCounts.map((count) {
            final selected = count == currentCount;
            return ChoiceChip(
              key: ValueKey('player-count-$count'),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedMode = GameModeX.modesForPlayerCount(count).first;
                  _resetSeatAssignments();
                });
              },
              selectedColor: _gold,
              checkmarkColor: const Color(0xFF102A23),
              backgroundColor: const Color(0xFF214238),
              side: BorderSide(
                color: selected ? _gold : const Color(0xFF456252),
                width: selected ? 1.6 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              label: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: selected
                        ? const Color(0xFF102A23)
                        : const Color(0xFFF5EEDD),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),
        const Text(
          'அணி அமைப்பு / Team Setup',
          style: TextStyle(fontSize: 18, color: Color(0xFFF5EEDD)),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: availableModes.map((mode) {
            final selected = mode == _selectedMode;
            return ChoiceChip(
              key: ValueKey('team-mode-${mode.name}'),
              selected: selected,
              onSelected: (_) {
                setState(() {
                  _selectedMode = mode;
                  _resetSeatAssignments();
                });
              },
              selectedColor: const Color(0xFF526A50),
              checkmarkColor: const Color(0xFFF5EEDD),
              backgroundColor: const Color(0xFF214238),
              side: BorderSide(
                color: selected ? _gold : const Color(0xFF456252),
                width: selected ? 1.6 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              label: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      mode.isTeamMode
                          ? '${mode.teamCount} அணிகள் × ${mode.playersPerTeam}'
                          : 'தனி நபர்',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFFF5EEDD),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      mode.formationLabel,
                      style: TextStyle(
                        fontSize: 14,
                        color: selected
                            ? const Color(0xFFF5EEDD)
                            : const Color(0xFFB8C7BE),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // Reusable featured menu card (with button)
  Widget _buildMenuCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonLabel,
    required IconData buttonIcon,
    required VoidCallback onButton,
    bool featured = false,
    bool iconBg = false,
    Widget? child,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: featured
              ? [const Color(0xFF2B5142), const Color(0xFF193B31)]
              : [const Color(0xFF244B3E), const Color(0xFF17382E)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: featured ? _gold : _gold.withValues(alpha: 0.5),
          width: featured ? 1.8 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.4),
              blurRadius: 12,
              offset: const Offset(0, 4)),
          if (featured)
            BoxShadow(
                color: _gold.withValues(alpha: 0.12),
                blurRadius: 10,
                spreadRadius: 1),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: iconBg
                      ? const RadialGradient(
                          colors: [Color(0xFFFFD54F), Color(0xFFD8BB83)])
                      : null,
                  color: iconBg ? null : _gold.withValues(alpha: 0.15),
                  border: iconBg
                      ? null
                      : Border.all(color: _gold.withValues(alpha: 0.4)),
                ),
                child: Icon(icon,
                    color: iconBg ? const Color(0xFF102A23) : _gold, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: Color(0xFFFFF8E7),
                            fontSize: 17,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Color(0xFFD4AF37), fontSize: 16)),
                  ],
                ),
              ),
            ],
          ),
          if (child != null) ...[const SizedBox(height: 14), child],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 64,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _gold,
                foregroundColor: const Color(0xFF102A23),
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: onButton,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(buttonIcon, size: 22),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Navigation card (tappable row with arrow)
  Widget _buildNavCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    final color = accentColor ?? _gold;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF244B3E), Color(0xFF17382E)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.5), width: 1.2),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 3))
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.15),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: Color(0xFFFFF8E7),
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 3),
                  Text(subtitle,
                      style: TextStyle(
                          color: color.withValues(alpha: 0.8), fontSize: 16)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}

class _GamePlayScreen extends StatelessWidget {
  final GameMode mode;
  final int coins;
  final List<PlayerProfile> profiles;
  final String channelName;
  final List<int> npcPlayerIndices;
  final int npcDifficulty;

  const _GamePlayScreen({
    required this.mode,
    required this.coins,
    required this.profiles,
    required this.channelName,
    this.npcPlayerIndices = const [],
    this.npcDifficulty = 1,
  });

  @override
  Widget build(BuildContext context) {
    final board = DaayakattaiBoard(
      initialMode: mode,
      initialProfiles: profiles,
      coinsPerPlayer: coins,
      npcPlayerIndices: npcPlayerIndices,
      npcDifficulty: npcDifficulty,
    );
    return Scaffold(
      backgroundColor: const Color(0xFF102A23),
      body: SafeArea(
        child: channelName == 'local-game'
            ? board
            : AgoraVideoHeader(channelName: channelName, child: board),
      ),
    );
  }
}
