import 'package:flutter/material.dart';
import '../services/daayakattai_storage_service.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<PlayerProfile> _profiles = [];
  List<MatchRecord> _history = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final profiles = await DaayakattaiStorageService.getProfiles();
    final history = await DaayakattaiStorageService.getMatchHistory();
    setState(() {
      _profiles = profiles;
      // Sort history descending by timestamp
      _history = history.reversed.toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Sort profiles by career wins descending to determine leader
    final leaderboard = List<PlayerProfile>.from(_profiles);
    leaderboard.sort((a, b) => b.gamesWon.compareTo(a.gamesWon));

    return Scaffold(
      backgroundColor: const Color(0xFF0C211C),
      appBar: AppBar(
        title: const Text(
          'புள்ளிகள் & வரலாறு • Stats',
          style: TextStyle(
              color: Color(0xFFD8BB83),
              fontWeight: FontWeight.bold,
              fontSize: 18),
        ),
        backgroundColor: const Color(0xFF173C32),
        elevation: 0,
        shape: const Border(
          bottom: BorderSide(color: Color(0x33E5B73B), width: 1),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF173C32), Color(0xFF102A23), Color(0xFF0C211C)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Career Leaderboard Card
              const Text(
                'விருதுகள் • Hall of Fame',
                style: TextStyle(
                    color: Color(0xFFD8BB83),
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF193B31),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                      color: const Color(0xFFD8BB83).withValues(alpha: 0.35),
                      width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: leaderboard.isEmpty
                    ? const Center(
                        child: Text(
                          'புள்ளிகள் இல்லை / No stats available.',
                          style: TextStyle(color: Colors.white38, fontSize: 15),
                        ),
                      )
                    : Column(
                        children: leaderboard.map((p) {
                          final idx = leaderboard.indexOf(p);
                          final rankEmoji = idx == 0
                              ? '🏆 '
                              : idx == 1
                                  ? '🥈 '
                                  : idx == 2
                                      ? '🥉 '
                                      : '👤 ';
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: Wrap(
                              spacing: 12,
                              runSpacing: 8,
                              children: [
                                Wrap(
                                  children: [
                                    Text(rankEmoji,
                                        style: const TextStyle(fontSize: 20)),
                                    Text(
                                      p.name,
                                      style: const TextStyle(
                                          color: Color(0xFFF1E4C4),
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                                Wrap(
                                  children: [
                                    Text(
                                      '${p.gamesWon} வெற்றி',
                                      style: const TextStyle(
                                          color: Color(0xFFD8BB83),
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${p.gamesPlayed} ஆட்டம்)',
                                      style: const TextStyle(
                                          color: Colors.white54, fontSize: 13),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 24),

              // Roll / Action Metrics list
              const Text(
                'தனிநபர் சாதனைகள் • Achievements',
                style: TextStyle(
                    color: Color(0xFFD8BB83),
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _profiles.isEmpty
                  ? const Text('பதிவுகள் இல்லை / No data loaded.',
                      style: TextStyle(color: Colors.white38))
                  : Column(
                      children: _profiles.map((p) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF193B31),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: const Color(0xFFD8BB83)
                                  .withValues(alpha: 0.3),
                              width: 1.2),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${p.avatarKey} ${p.name}',
                              style: const TextStyle(
                                  color: Color(0xFFF1E4C4),
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Text('🎲 தாயங்கள்: ${p.dhavamsRolled}',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 2),
                            Text('⚔️ வெட்டியவை: ${p.cutsMade}',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13)),
                          ],
                        ),
                      );
                    }).toList()),
              const SizedBox(height: 24),

              // Recent Match Logs
              const Text(
                'சமீபத்திய ஆட்டங்கள் • Recent Matches',
                style: TextStyle(
                    color: Color(0xFFD8BB83),
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              _history.isEmpty
                  ? const Text('ஆட்ட வரலாறு இல்லை / No matches logged yet.',
                      style: TextStyle(color: Colors.white38))
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _history.length,
                      itemBuilder: (context, index) {
                        final record = _history[index];
                        final dateStr =
                            '${record.timestamp.day}/${record.timestamp.month}/${record.timestamp.year}';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: const Color(0xFF193B31),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: const Color(0xFFD8BB83)
                                    .withValues(alpha: 0.3),
                                width: 1.2),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            title: Text(
                              'வெற்றி அணி: Team ${record.winnerTeamId}',
                              style: const TextStyle(
                                  color: Color(0xFFF1E4C4),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16),
                            ),
                            subtitle: Text(
                              'முறை: ${record.gameMode} • நேரம்: ${(record.durationSeconds / 60).round()} நிமிடம்',
                              style: const TextStyle(
                                  color: Colors.white54, fontSize: 13),
                            ),
                            trailing: Text(
                              dateStr,
                              style: const TextStyle(
                                  color: Color(0xFFD8BB83),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14),
                            ),
                          ),
                        );
                      },
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
