import 'package:flutter/material.dart';
import '../services/game_invitation.dart';
import '../services/player_identity_service.dart';

class InvitationEntryScreen extends StatefulWidget {
  const InvitationEntryScreen(
      {super.key,
      required this.invitation,
      this.identityService,
      this.onReady});
  final GameInvitation invitation;
  final PlayerIdentityService? identityService;
  final ValueChanged<InviteJoinRequest>? onReady;
  @override
  State<InvitationEntryScreen> createState() => _InvitationEntryScreenState();
}

class _InvitationEntryScreenState extends State<InvitationEntryScreen> {
  final _name = TextEditingController();
  late final PlayerIdentityService _identities =
      widget.identityService ?? PlayerIdentityService.shared;
  LocalPlayerIdentity? _player;
  bool _busy = true;
  bool _working = false;
  bool _didNotify = false;
  bool _saveFailed = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _name.text = widget.invitation.playerName ?? '';
    _resolve();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _resolve({bool submitted = false}) async {
    if (_working) return;
    if (submitted && !GameInvitation.validName(_name.text.trim())) {
      setState(() => _error =
          'உங்கள் பெயரை உள்ளிடுங்கள் / Please enter your name (1–80 characters).');
      return;
    }
    _working = true;
    setState(() {
      _busy = true;
      _error = null;
      _saveFailed = false;
    });
    try {
      final player = await _identities.resolve(widget.invitation,
          enteredName: submitted ? _name.text : null);
      if (!mounted) return;
      setState(() {
        _player = player;
        _busy = false;
      });
      if (player != null && !_didNotify) {
        _didNotify = true;
        widget.onReady?.call(
            InviteJoinRequest(invitation: widget.invitation, player: player));
      }
    } catch (_) {
      if (mounted)
        setState(() {
          _busy = false;
          _saveFailed = true;
          _error =
              'உங்கள் பெயரைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யுங்கள். / Could not save your player profile. Please try again.';
        });
    } finally {
      _working = false;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: const Text('குடும்ப அழைப்பு / Family invitation')),
        body: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_alt_outlined,
                      size: 64, color: Color(0xFFD8BB83)),
                  const SizedBox(height: 24),
                  if (_busy) ...[
                    const Text(
                        'உங்கள் அழைப்பைத் திறக்கிறோம் / Opening your invitation…',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 22, height: 1.5)),
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ] else if (_player != null) ...[
                    Text('வணக்கம், ${_player!.displayName}!',
                        key: const ValueKey('invited-player-welcome'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 30,
                            height: 1.4,
                            color: Color(0xFFD8BB83))),
                    const SizedBox(height: 16),
                    const Text(
                        'உங்கள் பெயர் சேமிக்கப்பட்டது / Your player profile is ready.\n\n'
                        'Live family play is not available yet. Your name is remembered for your next invitation.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 18, height: 1.6)),
                    const SizedBox(height: 24),
                    FilledButton(
                        onPressed: () => Navigator.of(context)
                            .popUntil((route) => route.isFirst),
                        child: const Text('முகப்பு / Game menu')),
                  ] else ...[
                    const Text('உங்கள் பெயர் என்ன? / What is your name?',
                        style: TextStyle(fontSize: 26, height: 1.4)),
                    const SizedBox(height: 12),
                    const Text(
                        'முதல் முறை மட்டும் / Just once. We will remember you.',
                        style: TextStyle(fontSize: 18, height: 1.5)),
                    const SizedBox(height: 24),
                    TextField(
                        key: const ValueKey('first-time-player-name'),
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        maxLength: 80,
                        style: const TextStyle(fontSize: 22),
                        decoration: const InputDecoration(
                            labelText: 'பெயர் / Your name',
                            border: OutlineInputBorder()),
                        onSubmitted: (_) => _resolve(submitted: true)),
                    if (_error != null)
                      Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(_error!,
                              style: const TextStyle(
                                  fontSize: 18, color: Color(0xFFFFCEBD)))),
                    const SizedBox(height: 16),
                    FilledButton(
                        key: const ValueKey('save-invited-player'),
                        onPressed: () => _resolve(submitted: true),
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Text(_saveFailed
                                ? 'மீண்டும் முயற்சி / Retry'
                                : 'தொடரலாம் / Continue'))),
                  ],
                ],
              )),
        ))),
      );
}
