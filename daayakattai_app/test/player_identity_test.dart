import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/services/game_invitation.dart';
import 'package:daayakattai_app/services/player_identity_service.dart';

class MemoryIdentityStore implements PlayerIdentityStore {
  String? value;
  bool failWrite = false;
  int writes = 0;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String next) async {
    if (failWrite) throw StateError('Storage unavailable');
    writes++;
    value = next;
  }
}

void main() {
  test('Named personal links adopt the assigned ID and Tamil name once',
      () async {
    final store = MemoryIdentityStore();
    final service = PlayerIdentityService(store: store);
    final player = await service.resolve(const GameInvitation(
        roomId: 'DAY123', playerId: 'player_grandpa', playerName: 'தாத்தா'));
    expect(player!.playerId, 'player_grandpa');
    expect(player.displayName, 'தாத்தா');
    final restarted = PlayerIdentityService(store: store);
    expect((await restarted.load())!.toJson(), player.toJson());
    final returning = await restarted.resolve(const GameInvitation(
        roomId: 'DAY456',
        playerId: 'different_seat',
        playerName: 'Another name'));
    expect(returning!.toJson(), player.toJson());
    expect(store.writes, 1);
  });
  test(
      'Unnamed first invitation asks for a name without writing a blank identity',
      () async {
    final store = MemoryIdentityStore();
    final service = PlayerIdentityService(store: store);
    const invite = GameInvitation(roomId: 'DAY123', playerId: 'reserved_seat');
    expect(await service.resolve(invite), isNull);
    expect(store.writes, 0);
    final player = await service.resolve(invite, enteredName: '  Grandpa  ');
    expect(player!.playerId, 'reserved_seat');
    expect(player.displayName, 'Grandpa');
    expect(
        (await PlayerIdentityService(store: store)
                .resolve(const GameInvitation(roomId: 'DAY456')))!
            .displayName,
        'Grandpa');
  });
  test('General invitation generates a stable internal ID without an account',
      () async {
    final store = MemoryIdentityStore();
    final player = await PlayerIdentityService(store: store)
        .resolve(const GameInvitation(roomId: 'DAY123'), enteredName: 'Amma');
    expect(player!.playerId, startsWith('player_'));
    expect(GameInvitation.validId(player.playerId), isTrue);
    expect((await PlayerIdentityService(store: store).load())!.playerId,
        player.playerId);
    final ids =
        List.generate(64, (_) => PlayerIdentityService.newPlayerId()).toSet();
    expect(ids.length, 64);
  });
  test('Concurrent invitation deliveries create only one device identity',
      () async {
    final store = MemoryIdentityStore();
    final service = PlayerIdentityService(store: store);
    final results = await Future.wait([
      service.resolve(
          const GameInvitation(roomId: 'DAY123', playerName: 'Grandpa')),
      service
          .resolve(const GameInvitation(roomId: 'DAY456', playerName: 'Amma')),
    ]);
    expect(results[0]!.toJson(), results[1]!.toJson());
    expect(store.writes, 1);
  });
  test('Failed storage does not report a saved identity and can be retried',
      () async {
    final store = MemoryIdentityStore()..failWrite = true;
    final service = PlayerIdentityService(store: store);
    const invite = GameInvitation(
        roomId: 'DAY123', playerId: 'grandpa', playerName: 'Grandpa');
    await expectLater(service.resolve(invite), throwsStateError);
    expect(store.value, isNull);
    store.failWrite = false;
    expect((await service.resolve(invite))!.playerId, 'grandpa');
  });
  test('Renaming preserves the player ID for future invitations', () async {
    final store = MemoryIdentityStore();
    final service = PlayerIdentityService(store: store);
    final player = await service
        .resolve(const GameInvitation(roomId: 'DAY123', playerName: 'Grandpa'));
    await service.rename('Thatha');
    final updated = await service.load();
    expect(updated!.playerId, player!.playerId);
    expect(updated.displayName, 'Thatha');
  });
  test('Corrupt saved identity is not silently replaced by an incoming URL',
      () async {
    final store = MemoryIdentityStore()
      ..value = jsonEncode({'playerId': 'bad/id', 'displayName': 'Grandpa'});
    await expectLater(
        PlayerIdentityService(store: store).resolve(
            const GameInvitation(roomId: 'DAY123', playerName: 'Amma')),
        throwsFormatException);
    expect(store.writes, 0);
  });
  test(
      'Plain URLs round-trip special characters and names through text sharing',
      () {
    const original = GameInvitation(
        roomId: 'DAY123',
        playerId: 'player_abc',
        playerName: 'தாத்தா & Grandpa + Family');
    for (final uri in [
      original.toUri(),
      original.toUri(
          baseUri: Uri.parse('http://localhost:8765/'), browserLink: true)
    ]) {
      final invite = GameInvitation.tryParse(Uri.parse(uri.toString()));
      expect(invite!.roomId, original.roomId);
      expect(invite.playerId, original.playerId);
      expect(invite.playerName, original.playerName);
    }
  });
  test('Legacy room links and installed-app URI shapes remain supported', () {
    for (final link in [
      'https://dhayam.app/join?room=DAY123',
      'https://daayakattai.app/join/DAY123',
      'dhayam://join?room=DAY123',
      'dhayam:/join?room=DAY123',
      'http://localhost:8765/#/join?room=DAY123'
    ]) {
      expect(GameInvitation.tryParse(Uri.parse(link))!.roomId, 'DAY123',
          reason: link);
    }
  });
  test('Malformed or unrelated links cannot change the player identity', () {
    for (final link in [
      'https://unrelated.example/join?room=DAY123',
      'http://daayakattai.app/join?room=DAY123',
      'https://daayakattai.app/join?room=',
      'https://daayakattai.app/join?room=DAY123&room=DAY456',
      'https://daayakattai.app/join/DAY123?room=DAY456',
      'https://daayakattai.app/join?room=DAY123&player=bad%2Fid',
      'https://daayakattai.app/join?room=DAY123&name=%00Grandpa',
      'dhayam://unrelated/join?room=DAY123'
    ]) {
      expect(GameInvitation.tryParse(Uri.parse(link)), isNull, reason: link);
    }
  });
}
