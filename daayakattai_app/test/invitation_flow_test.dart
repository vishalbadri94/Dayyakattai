import 'dart:convert';
import 'package:daayakattai_app/services/daayakattai_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:daayakattai_app/main.dart';
import 'package:daayakattai_app/screens/family_invitations_screen.dart';
import 'package:daayakattai_app/screens/invitation_entry_screen.dart';
import 'package:daayakattai_app/services/game_invitation.dart';
import 'package:daayakattai_app/services/player_identity_service.dart';
import 'player_identity_test.dart' show MemoryIdentityStore;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (_) async => null);
  });
  testWidgets('A named cold-start invitation skips menus and the name form',
      (tester) async {
    final store = MemoryIdentityStore();
    await tester.pumpWidget(DaayakattaiApp(
        initialLink: Uri.parse(
            'https://daayakattai.app/join?room=DAY123&player=grandpa_id&name=Grandpa'),
        identityService: PlayerIdentityService(store: store),
        enableExternalLinks: false));
    await tester.pumpAndSettle();
    expect(find.byType(InvitationEntryScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('first-time-player-name')), findsNothing);
    expect(find.text('வணக்கம், Grandpa!'), findsOneWidget);
    expect((await PlayerIdentityService(store: store).load())!.playerId,
        'grandpa_id');
    expect(tester.takeException(), isNull);
  });
  testWidgets(
      'Unnamed invitations ask once and later launches remember the name',
      (tester) async {
    final store = MemoryIdentityStore();
    Future<void> launch() async {
      await tester.pumpWidget(DaayakattaiApp(
          initialLink: Uri.parse('http://localhost:8765/#/join?room=DAY123'),
          identityService: PlayerIdentityService(store: store),
          enableExternalLinks: false));
      await tester.pumpAndSettle();
    }

    await launch();
    await tester.enterText(
        find.byKey(const ValueKey('first-time-player-name')), 'Grandma');
    await tester.tap(find.byKey(const ValueKey('save-invited-player')));
    await tester.pumpAndSettle();
    expect(find.text('வணக்கம், Grandma!'), findsOneWidget);
    final id = (await PlayerIdentityService(store: store).load())!.playerId;
    await tester.pumpWidget(const SizedBox.shrink());
    await launch();
    expect(find.byKey(const ValueKey('first-time-player-name')), findsNothing);
    expect(find.text('வணக்கம், Grandma!'), findsOneWidget);
    expect((await PlayerIdentityService(store: store).load())!.playerId, id);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Missing name cannot create an empty profile', (tester) async {
    final store = MemoryIdentityStore();
    await tester.pumpWidget(MaterialApp(
        home: InvitationEntryScreen(
            invitation: const GameInvitation(roomId: 'DAY123'),
            identityService: PlayerIdentityService(store: store))));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('save-invited-player')));
    await tester.pumpAndSettle();
    expect(store.writes, 0);
    expect(find.textContaining('Please enter your name'), findsOneWidget);
  });
  testWidgets(
      'Storage failure shows a retry and never claims identity is ready',
      (tester) async {
    final store = MemoryIdentityStore()..failWrite = true;
    await tester.pumpWidget(MaterialApp(
        home: InvitationEntryScreen(
            invitation:
                const GameInvitation(roomId: 'DAY123', playerName: 'Grandpa'),
            identityService: PlayerIdentityService(store: store))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('invited-player-welcome')), findsNothing);
    expect(find.textContaining('Could not save'), findsOneWidget);
    store.failWrite = false;
    await tester.ensureVisible(find.text('மீண்டும் முயற்சி / Retry'));
    await tester.tap(find.text('மீண்டும் முயற்சி / Retry'));
    await tester.pumpAndSettle();
    expect(find.text('வணக்கம், Grandpa!'), findsOneWidget);
  });
  testWidgets('Host can add a named player and copy a plain personal URL',
      (tester) async {
    String? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData')
        copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(useMaterial3: true),
        home: const FamilyInvitationsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add-invited-player')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('invite-player-name')), 'Grandpa');
    await tester.tap(find.text('சேர் / Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('நகலெடு / Copy link'));
    await tester.pumpAndSettle();
    final invite = GameInvitation.tryParse(Uri.parse(copied!));
    expect(invite!.playerName, 'Grandpa');
    expect(invite.playerId, startsWith('player_'));
    expect(invite.roomId, startsWith('DAY'));
    expect(find.text('பகிர் / Share'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('Remembered identity appears in profiles and a rename keeps the same ID',
      () async {
    final values = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
            (call) async {
      final args = call.arguments as Map;
      if (call.method == 'read') return values[args['key']];
      if (call.method == 'write')
        values[args['key'] as String] = args['value'] as String;
      return null;
    });
    final me = await PlayerIdentityService.shared.resolve(const GameInvitation(
        roomId: 'DAY123', playerId: 'player_self', playerName: 'Thatha'));
    final profiles = await DaayakattaiStorageService.getProfiles();
    final profile = profiles.singleWhere((p) => p.id == me!.playerId);
    expect(profile.name, 'Thatha');
    await DaayakattaiStorageService.saveProfile(
        PlayerProfile.fromJson({...profile.toJson(), 'name': 'Grandpa'}));
    final saved = jsonDecode(values[SecurePlayerIdentityStore.storageKey]!);
    expect(saved['playerId'], 'player_self');
    expect(saved['displayName'], 'Grandpa');
  });

  for (final width in [320.0, 412.0]) {
    testWidgets('Invitation screens fit width $width with large text',
        (tester) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      Widget screen(Widget child) => MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!),
          home: child);
      await tester.pumpWidget(screen(InvitationEntryScreen(
          invitation: const GameInvitation(roomId: 'DAY123'),
          identityService:
              PlayerIdentityService(store: MemoryIdentityStore()))));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.enterText(
          find.byKey(const ValueKey('first-time-player-name')), 'Grandpa');
      await tester
          .ensureVisible(find.byKey(const ValueKey('save-invited-player')));
      await tester.tap(find.byKey(const ValueKey('save-invited-player')));
      await tester.pumpAndSettle();
      expect(find.text('வணக்கம், Grandpa!'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(screen(const FamilyInvitationsScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
