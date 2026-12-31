import 'package:flutter/material.dart';
import '../services/daayakattai_storage_service.dart';

class FamilyGroupScreen extends StatefulWidget {
  const FamilyGroupScreen({super.key});

  @override
  State<FamilyGroupScreen> createState() => _FamilyGroupScreenState();
}

class _FamilyGroupScreenState extends State<FamilyGroupScreen> {
  List<FamilyGroup> _groups = [];
  List<PlayerProfile> _allProfiles = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final groups = await DaayakattaiStorageService.getFamilyGroups();
    final profiles = await DaayakattaiStorageService.getProfiles();
    setState(() {
      _groups = groups;
      _allProfiles = profiles;
    });
  }

  void _showGroupDialog([FamilyGroup? group]) {
    final isEdit = group != null;
    final nameController = TextEditingController(text: group?.name ?? '');
    final List<String> selectedMemberIds = List.from(group?.memberIds ?? []);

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
                isEdit ? 'Edit Family Group' : 'Create Family Group',
                style: const TextStyle(
                    color: Color(0xFFF1E4C4), fontWeight: FontWeight.bold),
              ),
              content: SizedBox(
                width: double.maxFinite,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Family Name',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 8),
                      TextField(
                        controller: nameController,
                        style:
                            const TextStyle(color: Colors.white, fontSize: 18),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0x33000000),
                          hintText: 'e.g. Badri Family',
                          hintStyle: const TextStyle(color: Colors.white30),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text('Select Members',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 16)),
                      const SizedBox(height: 8),
                      _allProfiles.isEmpty
                          ? const Text(
                              'No profiles found. Create profiles first.',
                              style: TextStyle(color: Colors.white30))
                          : Column(
                              children: _allProfiles.map((p) {
                                final isSel = selectedMemberIds.contains(p.id);
                                return CheckboxListTile(
                                  activeColor: const Color(0xFFD8BB83),
                                  checkColor: const Color(0xFF102A23),
                                  title: Text('${p.avatarKey}  ${p.name}',
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 18)),
                                  value: isSel,
                                  onChanged: (bool? val) {
                                    setDialogState(() {
                                      if (val == true) {
                                        selectedMemberIds.add(p.id);
                                      } else {
                                        selectedMemberIds.remove(p.id);
                                      }
                                    });
                                  },
                                );
                              }).toList(),
                            ),
                    ],
                  ),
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
                    final newGroup = FamilyGroup(
                      id: isEdit
                          ? group.id
                          : DateTime.now().millisecondsSinceEpoch.toString(),
                      name: nameController.text.trim(),
                      memberIds: selectedMemberIds,
                    );
                    await DaayakattaiStorageService.saveFamilyGroup(newGroup);
                    Navigator.pop(context);
                    _loadData();
                  },
                  child: Text(isEdit ? 'Save' : 'Create',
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
          'குடும்ப குழுக்கள் • Family Groups',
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
        onPressed: () => _showGroupDialog(),
        icon: const Icon(Icons.group_add_rounded, size: 22),
        label: const Text('குழு உருவாக்கு / Create Group',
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
        child: _groups.isEmpty
            ? const Center(
                child: Text(
                  'குடும்ப குழுக்கள் இல்லை / No family groups created yet.',
                  style: TextStyle(color: Colors.white38, fontSize: 16),
                ),
              )
            : ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                itemCount: _groups.length,
                itemBuilder: (context, index) {
                  final g = _groups[index];
                  // Resolve member names for display
                  final memberNames = g.memberIds
                      .map((id) {
                        final p = _allProfiles.firstWhere(
                          (p) => p.id == id,
                          orElse: () => PlayerProfile(
                              id: '',
                              name: 'Unknown',
                              colorHex: '',
                              avatarKey: ''),
                        );
                        return p.name;
                      })
                      .where((name) => name != 'Unknown')
                      .join(', ');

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
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  g.name,
                                  style: const TextStyle(
                                      color: Color(0xFFF1E4C4),
                                      fontSize: 19,
                                      fontWeight: FontWeight.bold),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit_outlined,
                                        color: Color(0xFFD8BB83), size: 22),
                                    tooltip: 'திருத்து / Edit',
                                    onPressed: () => _showGroupDialog(g),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        color: Color(0xFFFF5252),
                                        size: 22),
                                    tooltip: 'நீக்கு / Delete',
                                    onPressed: () async {
                                      await DaayakattaiStorageService
                                          .deleteFamilyGroup(g.id);
                                      _loadData();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              const Icon(Icons.people_outline,
                                  color: Color(0xFFD8BB83), size: 18),
                              const SizedBox(width: 6),
                              Text(
                                'உறுப்பினர்கள் / Members: ${g.memberIds.length}',
                                style: const TextStyle(
                                    color: Color(0xFFD8BB83),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            memberNames.isEmpty
                                ? 'உறுப்பினர்கள் இல்லை / No members added yet.'
                                : memberNames,
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 14),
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
