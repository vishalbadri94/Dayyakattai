import '../services/player_identity_service.dart';
import 'package:flutter/material.dart';
import '../services/daayakattai_storage_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  List<PlayerProfile> _profiles = [];
  String? _ownPlayerId;

  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final list = await DaayakattaiStorageService.getProfiles();
    String? own;
    try {
      own = (await PlayerIdentityService.shared.load())?.playerId;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _profiles = list;
      _ownPlayerId = own;
    });
  }

  void _showProfileDialog([PlayerProfile? profile]) {
    final isEdit = profile != null;
    final nameController = TextEditingController(text: profile?.name ?? '');
    String selectedColor = profile?.colorHex ?? '0xFFD62E2E';
    String selectedAvatar = profile?.avatarKey ?? '👴';

    final List<String> colors = [
      '0xFFD62E2E', // Red
      '0xFF2E6FD6', // Blue
      '0xFF2E9E4F', // Green
      '0xFFF4C531', // Yellow
      '0xFF9C27B0', // Purple
      '0xFFE91E63', // Pink
    ];

    final List<String> avatars = [
      '👴',
      '👵',
      '👨',
      '👩',
      '👦',
      '👧',
      '🦁',
      '🦉',
      '🦊',
      '🐻'
    ];

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF102A23),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0xFFD8BB83), width: 2),
              ),
              title: Text(
                isEdit ? 'Edit Profile' : 'New Family Member',
                style: const TextStyle(
                    color: Color(0xFFF1E4C4), fontWeight: FontWeight.bold),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name Field
                    const Text('Name',
                        style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0x33000000),
                        hintText: 'e.g. Grandma',
                        hintStyle: const TextStyle(color: Colors.white30),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Avatar Picker
                    const Text('Select Avatar',
                        style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 52,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: avatars.map((av) {
                          final isSel = selectedAvatar == av;
                          return GestureDetector(
                            onTap: () =>
                                setDialogState(() => selectedAvatar = av),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSel
                                    ? const Color(0xFFD8BB83)
                                    : Colors.transparent,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: Text(av,
                                  style: const TextStyle(fontSize: 24)),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Color Picker
                    const Text('Preferred Pawn Color',
                        style: TextStyle(color: Colors.white70, fontSize: 16)),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: colors.map((colHex) {
                        final color = Color(int.parse(colHex));
                        final isSel = selectedColor == colHex;
                        return GestureDetector(
                          onTap: () =>
                              setDialogState(() => selectedColor = colHex),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color:
                                    isSel ? Colors.white : Colors.transparent,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4)
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel',
                      style: TextStyle(color: Colors.white70)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD8BB83),
                    foregroundColor: const Color(0xFF102A23),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () async {
                    if (nameController.text.trim().isEmpty) return;
                    final newProfile = PlayerProfile(
                      id: isEdit
                          ? profile.id
                          : PlayerIdentityService.newPlayerId(),
                      name: nameController.text.trim(),
                      colorHex: selectedColor,
                      avatarKey: selectedAvatar,
                      gamesPlayed: isEdit ? profile.gamesPlayed : 0,
                      gamesWon: isEdit ? profile.gamesWon : 0,
                      dhavamsRolled: isEdit ? profile.dhavamsRolled : 0,
                      cutsMade: isEdit ? profile.cutsMade : 0,
                    );
                    await DaayakattaiStorageService.saveProfile(newProfile);
                    Navigator.pop(context);
                    _loadProfiles();
                  },
                  child: Text(isEdit ? 'Save' : 'Add',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0C211C),
      appBar: AppBar(
        title: const Text(
          'குடும்ப உறுப்பினர்கள் • Profiles',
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
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFFD8BB83),
        foregroundColor: const Color(0xFF102A23),
        elevation: 4,
        onPressed: () => _showProfileDialog(),
        icon: const Icon(Icons.person_add_alt_1_rounded, size: 22),
        label: const Text('சேர் / Add Member',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF173C32), Color(0xFF102A23), Color(0xFF0C211C)],
          ),
        ),
        child: _profiles.isEmpty
            ? const Center(
                child: Text(
                  'சுயவிவரங்கள் இல்லை / No profiles created yet.',
                  style: TextStyle(color: Colors.white38, fontSize: 16),
                ),
              )
            : ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                itemCount: _profiles.length,
                itemBuilder: (context, index) {
                  final p = _profiles[index];
                  final col = Color(int.parse(p.colorHex));
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF193B31),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color:
                              const Color(0xFFD8BB83).withValues(alpha: 0.35),
                          width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: col.withValues(alpha: 0.2),
                        radius: 26,
                        child: Text(p.avatarKey,
                            style: const TextStyle(fontSize: 26)),
                      ),
                      title: Text(
                        p.name,
                        style: const TextStyle(
                            color: Color(0xFFF1E4C4),
                            fontSize: 18,
                            fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        'ஆடியவை / Played: ${p.gamesPlayed}  •  வெற்றி / Won: ${p.gamesWon}',
                        style: const TextStyle(
                            color: Colors.white60, fontSize: 13),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: col,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white54, width: 1.5),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined,
                                color: Color(0xFFD8BB83), size: 22),
                            tooltip: 'திருத்து / Edit',
                            onPressed: () => _showProfileDialog(p),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline_rounded,
                                color: Color(0xFFFF5252), size: 22),
                            tooltip: p.id == _ownPlayerId
                                ? 'உங்கள் சுயவிவரம் / Your profile'
                                : 'நீக்கு / Delete',
                            onPressed: p.id == _ownPlayerId
                                ? null
                                : () async {
                                    await DaayakattaiStorageService
                                        .deleteProfile(p.id);
                                    _loadProfiles();
                                  },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
