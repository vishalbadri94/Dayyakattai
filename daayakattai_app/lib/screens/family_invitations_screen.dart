import 'package:flutter/material.dart';
import '../services/daayakattai_storage_service.dart';
import '../services/game_invitation.dart';
import '../services/game_invitation_sharing.dart';
import '../services/player_identity_service.dart';

/// Organisers prepare personal, text-shareable invitations. No fake presence.
class FamilyInvitationsScreen extends StatefulWidget {
  const FamilyInvitationsScreen({super.key});
  @override
  State<FamilyInvitationsScreen> createState() =>
      _FamilyInvitationsScreenState();
}

class _FamilyInvitationsScreenState extends State<FamilyInvitationsScreen> {
  late final String _roomId =
      'DAY${PlayerIdentityService.newPlayerId().substring(7)}';
  List<PlayerProfile> _profiles = [];
  final List<PlayerProfile> _invited = [];
  @override
  void initState() {
    super.initState();
    _loadProfiles();
  }

  Future<void> _loadProfiles() async {
    final profiles = await DaayakattaiStorageService.getProfiles();
    if (mounted) setState(() => _profiles = profiles);
  }

  GameInvitation _invitation(PlayerProfile player) => GameInvitation(
      roomId: _roomId, playerId: player.id, playerName: player.name);

  Future<void> _addPlayer() async {
    final name = await showDialog<String>(
        context: context,
        builder: (_) => _AddInvitedPlayerDialog(profiles: _profiles));
    if (!mounted || name == null) return;
    setState(() => _invited.add(PlayerProfile(
        id: PlayerIdentityService.newPlayerId(),
        name: name,
        colorHex: '0xFFD8BB83',
        avatarKey: '👤')));
  }

  Future<void> _send(PlayerProfile? player, {required bool copy}) async {
    final invitation =
        player == null ? GameInvitation(roomId: _roomId) : _invitation(player);
    try {
      if (copy) {
        await GameInvitationSharing.copy(invitation);
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text(
                  'இணைப்பு நகலெடுக்கப்பட்டது / Link copied. Paste it in any message.')));
      } else {
        await GameInvitationSharing.share(invitation);
      }
    } catch (_) {
      if (!mounted) return;
      await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
                title: const Text('உங்கள் இணைப்பு / Your invitation link'),
                content: SelectableText(GameInvitationSharing.link(invitation),
                    style: const TextStyle(fontSize: 18)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('சரி / Done'))
                ],
              ));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('குடும்பத்தை அழைக்க / Invite family')),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const Text('A personal link for each player',
                style: TextStyle(fontSize: 28, color: Color(0xFFD8BB83))),
            const SizedBox(height: 12),
            const Text(
                'Add their name. Copy the link into any message, or share it through your favourite app. '
                'Their name is filled in when they open it.',
                style: TextStyle(fontSize: 18, height: 1.6)),
            const SizedBox(height: 16),
            const Text(
                'Player invitations are ready to try. Live family games are not available yet.',
                style: TextStyle(
                    fontSize: 18, height: 1.5, color: Color(0xFFFFD89C))),
            const SizedBox(height: 24),
            FilledButton.icon(
                key: const ValueKey('add-invited-player'),
                onPressed: _addPlayer,
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('வீரரைச் சேர் / Add player')),
            const SizedBox(height: 24),
            ..._invited.map((player) => Card(
                color: const Color(0xFF21483C),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(player.name,
                            style: const TextStyle(
                                fontSize: 24, color: Color(0xFFF5EEDD))),
                        const SizedBox(height: 12),
                        Wrap(spacing: 12, runSpacing: 12, children: [
                          OutlinedButton.icon(
                              onPressed: () => _send(player, copy: true),
                              icon: const Icon(Icons.copy),
                              label: const Text('நகலெடு / Copy link')),
                          FilledButton.icon(
                              onPressed: () => _send(player, copy: false),
                              icon: const Icon(Icons.share),
                              label: const Text('பகிர் / Share')),
                        ]),
                      ]),
                ))),
            const SizedBox(height: 24),
            const Text(
                'Or share a general invitation. A first-time player enters their name once.',
                style: TextStyle(fontSize: 18, height: 1.5)),
            const SizedBox(height: 12),
            Wrap(spacing: 12, runSpacing: 12, children: [
              OutlinedButton.icon(
                  onPressed: () => _send(null, copy: true),
                  icon: const Icon(Icons.copy),
                  label: const Text('பொது இணைப்பு / Copy general link')),
              OutlinedButton.icon(
                  onPressed: () => _send(null, copy: false),
                  icon: const Icon(Icons.share),
                  label: const Text('பகிர் / Share general link')),
            ]),
          ]),
        ))),
      );
}

class _AddInvitedPlayerDialog extends StatefulWidget {
  const _AddInvitedPlayerDialog({required this.profiles});
  final List<PlayerProfile> profiles;
  @override
  State<_AddInvitedPlayerDialog> createState() =>
      _AddInvitedPlayerDialogState();
}

class _AddInvitedPlayerDialogState extends State<_AddInvitedPlayerDialog> {
  final _name = TextEditingController();
  String? _error;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('வீரரைச் சேர் / Add a player'),
        content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (widget.profiles.isNotEmpty)
            DropdownButtonFormField<String>(
                isExpanded: true,
                decoration: const InputDecoration(
                    labelText: 'குடும்ப உறுப்பினர் / Family member'),
                items: widget.profiles
                    .map((p) => DropdownMenuItem(
                        value: p.id,
                        child: Text(p.name, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (id) {
                  _name.text =
                      widget.profiles.firstWhere((p) => p.id == id).name;
                }),
          const SizedBox(height: 20),
          TextField(
              key: const ValueKey('invite-player-name'),
              controller: _name,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              style: const TextStyle(fontSize: 20),
              decoration: InputDecoration(
                  labelText: 'பெயர் / Player name',
                  errorText: _error,
                  border: const OutlineInputBorder())),
        ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ரத்து / Cancel')),
          FilledButton(
              onPressed: () {
                if (!GameInvitation.validName(_name.text)) {
                  setState(() => _error = 'பெயரை உள்ளிடுங்கள் / Enter a name');
                  return;
                }
                Navigator.pop(context, _name.text.trim());
              },
              child: const Text('சேர் / Add')),
        ],
      );
}
