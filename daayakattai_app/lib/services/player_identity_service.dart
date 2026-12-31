import 'dart:convert';
import 'dart:math';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'game_invitation.dart';

class LocalPlayerIdentity {
  const LocalPlayerIdentity(
      {required this.playerId, required this.displayName});
  final String playerId;
  final String displayName;
  Map<String, String> toJson() =>
      {'playerId': playerId, 'displayName': displayName};
  factory LocalPlayerIdentity.fromJson(Map<String, dynamic> json) {
    final id = json['playerId'];
    final name = json['displayName'];
    if (id is! String ||
        !GameInvitation.validId(id) ||
        name is! String ||
        (name.isNotEmpty && !GameInvitation.validName(name))) {
      throw const FormatException('Invalid saved player identity');
    }
    return LocalPlayerIdentity(playerId: id, displayName: name.trim());
  }
}

abstract class PlayerIdentityStore {
  Future<String?> read();
  Future<void> write(String value);
}

class SecurePlayerIdentityStore implements PlayerIdentityStore {
  static const storageKey = 'daayakattai_local_player_identity_v1';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  @override
  Future<String?> read() =>
      _storage.read(key: storageKey).timeout(const Duration(seconds: 1));
  @override
  Future<void> write(String value) => _storage
      .write(key: storageKey, value: value)
      .timeout(const Duration(seconds: 1));
}

class PlayerIdentityService {
  PlayerIdentityService({PlayerIdentityStore? store})
      : _store = store ?? SecurePlayerIdentityStore();
  static final shared = PlayerIdentityService();
  final PlayerIdentityStore _store;
  Future<void>? _tail;

  static String newPlayerId() {
    final random = Random.secure();
    return 'player_${base64Url.encode(List.generate(16, (_) => random.nextInt(256))).replaceAll('=', '')}';
  }

  Future<LocalPlayerIdentity?> load() async {
    final raw = await _store.read();
    if (raw == null || raw.isEmpty) return null;
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic>)
      throw const FormatException('Invalid saved identity');
    return LocalPlayerIdentity.fromJson(json);
  }

  Future<void> rename(String name) {
    final operation = (_tail ?? Future<void>.value()).then((_) async {
      if (!GameInvitation.validName(name))
        throw const FormatException('Invalid player name');
      final existing = await load();
      if (existing == null) return;
      await _store.write(jsonEncode(LocalPlayerIdentity(
              playerId: existing.playerId, displayName: name.trim())
          .toJson()));
    });
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }

  /// A returning device keeps its identity; a room's invited seat stays separate.
  /// A null result means the first-time player needs to enter their name.
  Future<LocalPlayerIdentity?> resolve(GameInvitation invitation,
      {String? enteredName}) {
    final operation = (_tail ?? Future<void>.value()).then((_) async {
      if (!GameInvitation.validId(invitation.roomId) ||
          (invitation.playerId != null &&
              !GameInvitation.validId(invitation.playerId!))) {
        throw const FormatException('Invalid invitation identity');
      }
      final existing = await load();
      if (existing != null && existing.displayName.isNotEmpty) return existing;
      final name = (enteredName ?? invitation.playerName ?? '').trim();
      if (name.isEmpty) return null;
      if (!GameInvitation.validName(name))
        throw const FormatException('Please enter a name of 1–80 characters.');
      final identity = LocalPlayerIdentity(
          playerId: existing?.playerId ?? invitation.playerId ?? newPlayerId(),
          displayName: name);
      await _store.write(jsonEncode(identity.toJson()));
      return identity;
    });
    _tail = operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }
}

class InviteJoinRequest {
  const InviteJoinRequest({required this.invitation, required this.player});
  final GameInvitation invitation;
  final LocalPlayerIdentity player;
}
