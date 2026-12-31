/// A seat invitation, not proof of authentication or of a live game connection.
class GameInvitation {
  const GameInvitation({required this.roomId, this.playerId, this.playerName});
  final String roomId;
  final String? playerId;
  final String? playerName;

  static bool validId(String value) =>
      RegExp(r'^[A-Za-z0-9_-]{1,128}$').hasMatch(value);
  static bool validName(String value) =>
      value.trim().isNotEmpty &&
      value.trim().length <= 80 &&
      !RegExp(r'[\x00-\x1F\x7F]').hasMatch(value);

  static GameInvitation? tryParse(Uri uri) {
    try {
      final web = ['http', 'https'].contains(uri.scheme);
      final local = ['localhost', '127.0.0.1', '::1'].contains(uri.host);
      const configured = String.fromEnvironment('GAME_INVITE_BASE_URL');
      final configuredHost =
          configured.isEmpty ? null : Uri.tryParse(configured)?.host;
      final trustedHost = [
        'daayakattai.app',
        'dhayam.app',
        if (configuredHost != null) configuredHost
      ].contains(uri.host);
      final custom = ['dhayam', 'daayakattai'].contains(uri.scheme);
      if (custom && uri.host.isNotEmpty && uri.host != 'join') return null;
      if (!(web && (local || (trustedHost && uri.scheme == 'https'))) &&
          !custom) return null;
      final route =
          uri.fragment.startsWith('/join') ? Uri.parse(uri.fragment) : uri;
      if (route.queryParametersAll.values.any((values) => values.length != 1))
        return null;
      final parts = route.pathSegments;
      final customJoin = custom && uri.host == 'join' && parts.isEmpty;
      final join = parts.isNotEmpty && parts.first == 'join';
      if (!join && !customJoin && !(local && parts.isEmpty)) return null;
      if (join && parts.length > 2) return null;
      final pathRoom = join && parts.length == 2 ? parts[1] : null;
      final queryRoom = route.queryParameters['room'];
      if (pathRoom != null && queryRoom != null && pathRoom != queryRoom)
        return null;
      final room = pathRoom ?? queryRoom;
      final player = route.queryParameters['player'];
      final name = route.queryParameters['name']?.trim();
      if (room == null || !validId(room)) return null;
      if (player != null && !validId(player)) return null;
      if (name != null && name.isNotEmpty && !validName(name)) return null;
      return GameInvitation(
          roomId: room,
          playerId: player,
          playerName: name == null || name.isEmpty ? null : name);
    } on FormatException {
      return null;
    }
  }

  Uri toUri({Uri? baseUri, bool browserLink = false}) {
    if (!validId(roomId) ||
        (playerId != null && !validId(playerId!)) ||
        (playerName != null && !validName(playerName!))) {
      throw ArgumentError('Invalid invitation details');
    }
    final query = <String, String>{
      'room': roomId,
      if (playerId != null) 'player': playerId!,
      if (playerName != null) 'name': playerName!.trim()
    };
    final base = baseUri ?? Uri.parse('https://daayakattai.app/');
    if (browserLink) {
      return base.replace(
          query: '',
          fragment: Uri(path: '/join', queryParameters: query).toString());
    }
    return base.replace(path: '/join', queryParameters: query, fragment: '');
  }
}
