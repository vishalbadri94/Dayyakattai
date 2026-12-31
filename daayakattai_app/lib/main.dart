import 'dart:async';
import 'package:app_links/app_links.dart';
import 'services/game_invitation.dart';
import 'services/player_identity_service.dart';
import 'screens/invitation_entry_screen.dart';
import 'package:flutter/material.dart';
import 'screens/profile_screen.dart';
import 'screens/family_group_screen.dart';
import 'screens/home_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/onboarding_screen.dart';

void main() {
  runApp(const DaayakattaiApp());
}

class DaayakattaiApp extends StatefulWidget {
  const DaayakattaiApp(
      {super.key,
      this.initialLink,
      this.identityService,
      this.enableExternalLinks = true});
  final Uri? initialLink;
  final PlayerIdentityService? identityService;
  final bool enableExternalLinks;
  @override
  State<DaayakattaiApp> createState() => _DaayakattaiAppState();
}

class _DaayakattaiAppState extends State<DaayakattaiApp>
    with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _links;
  Timer? _initialLinkTimer;
  Completer<Uri?>? _pendingInitialLink;
  String? _activeInvitation;
  late final Uri _launchUri;
  @override
  void initState() {
    super.initState();
    _launchUri = widget.initialLink ?? Uri.base;
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _startInvitations());
  }

  Future<void> _startInvitations() async {
    _openLink(_launchUri);
    if (!widget.enableExternalLinks) return;
    try {
      final appLinks = AppLinks();
      _links = appLinks.uriLinkStream.listen(_openLink, onError: (Object _) {});
      final lookup = Completer<Uri?>();
      _pendingInitialLink = lookup;
      _initialLinkTimer = Timer(const Duration(seconds: 1), () {
        if (!lookup.isCompleted) lookup.complete(null);
      });
      unawaited(appLinks.getInitialLink().then<void>((uri) {
        if (!lookup.isCompleted) lookup.complete(uri);
      }, onError: (Object _, StackTrace __) {
        if (!lookup.isCompleted) lookup.complete(null);
      }));
      final initial = await lookup.future;
      _initialLinkTimer?.cancel();
      if (initial != null) _openLink(initial);
    } catch (_) {/* Normal game menus never wait for link support. */}
  }

  bool _openLink(Uri uri) {
    if (!mounted) return false;
    final absolute = uri.hasScheme ? uri : Uri.base.resolveUri(uri);
    final invitation = GameInvitation.tryParse(absolute);
    if (invitation == null) return false;
    final key =
        '${invitation.roomId}/${invitation.playerId}/${invitation.playerName}';
    if (_activeInvitation == key) return true;
    final navigator = _navigator.currentState;
    if (navigator == null) return false;
    _activeInvitation = key;
    navigator
        .pushAndRemoveUntil<void>(
            MaterialPageRoute(
                builder: (_) => InvitationEntryScreen(
                    invitation: invitation,
                    identityService: widget.identityService)),
            (route) => route.isFirst)
        .whenComplete(() {
      if (_activeInvitation == key) _activeInvitation = null;
    });
    return true;
  }

  @override
  Future<bool> didPushRouteInformation(
          RouteInformation routeInformation) async =>
      _openLink(routeInformation.uri);
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _links?.cancel();
    _initialLinkTimer?.cancel();
    final lookup = _pendingInitialLink;
    if (lookup != null && !lookup.isCompleted) lookup.complete(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      initialRoute: '/',
      title: 'Family Daayakattai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF102A23), // Match raw silk red
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFD8BB83), // Gold/Brass seed color
          brightness: Brightness.dark,
          primary: const Color(0xFFD8BB83),
          secondary: const Color(0xFFD62E2E), // Red Team color
        ),
        useMaterial3: true,
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: const Color(0xFFF5EEDD),
              displayColor: const Color(0xFFF5EEDD),
            ),
        filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 18),
          backgroundColor: const Color(0xFFD8BB83),
          foregroundColor: const Color(0xFF102A23),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        )),
        outlinedButtonTheme: OutlinedButtonThemeData(
            style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 64),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          textStyle: const TextStyle(fontSize: 18),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        )),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 64),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        )),
        iconButtonTheme: IconButtonThemeData(
            style: IconButton.styleFrom(
          minimumSize: const Size(64, 64),
        )),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF102A23),
          foregroundColor: Color(0xFFF5EEDD),
          centerTitle: false,
          toolbarHeight: 72,
        ),
      ),
      home: const DaayakattaiDashboardScreen(),
      routes: {
        '/dashboard': (context) => const DaayakattaiDashboardScreen(),
        '/onboarding': (context) => const OnboardingScreen(),
      },
    );
  }
}

class DaayakattaiDashboardScreen extends StatefulWidget {
  const DaayakattaiDashboardScreen({super.key});

  @override
  State<DaayakattaiDashboardScreen> createState() =>
      _DaayakattaiDashboardScreenState();
}

class _DaayakattaiDashboardScreenState
    extends State<DaayakattaiDashboardScreen> {
  int _currentIndex = 0;

  final List<Widget> _tabs = [
    const HomeScreen(),
    const ProfileScreen(),
    const FamilyGroupScreen(),
    const StatsScreen(),
    const SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    const labels = [
      'ஆட்டம்',
      'வீரர்கள்',
      'குடும்பம்',
      'சாதனைகள்',
      'அமைப்புகள்'
    ];
    const english = ['Play', 'Players', 'Family', 'History', 'Settings'];
    const icons = [
      Icons.spa_outlined,
      Icons.person_outline,
      Icons.people_outline,
      Icons.emoji_events_outlined,
      Icons.settings_outlined
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 1000;
      final content = SafeArea(
          child: _currentIndex == 0
              ? _tabs[0]
              : Center(
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: _tabs[_currentIndex])));
      return Scaffold(
        body: wide
            ? Row(children: [
                NavigationRail(
                  backgroundColor: const Color(0xFF0C211C),
                  extended: true,
                  minExtendedWidth: 200,
                  selectedIndex: _currentIndex,
                  onDestinationSelected: (index) =>
                      setState(() => _currentIndex = index),
                  leading: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Icon(Icons.spa_outlined,
                          size: 36, color: Color(0xFFD8BB83))),
                  destinations: List.generate(
                      5,
                      (index) => NavigationRailDestination(
                          icon: Icon(icons[index]),
                          label: Text('${english[index]} / ${labels[index]}'))),
                ),
                const VerticalDivider(width: 1, color: Color(0xFF365449)),
                Expanded(child: content),
              ])
            : content,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                height: 80,
                backgroundColor: const Color(0xFF0C211C),
                indicatorColor: const Color(0xFF365449),
                selectedIndex: _currentIndex,
                labelBehavior:
                    NavigationDestinationLabelBehavior.onlyShowSelected,
                onDestinationSelected: (index) =>
                    setState(() => _currentIndex = index),
                destinations: List.generate(
                    5,
                    (index) => NavigationDestination(
                        icon: Icon(icons[index]),
                        label: labels[index],
                        tooltip: english[index])),
              ),
      );
    });
  }
}
