import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'game_invitation.dart';

class GameInvitationSharing {
  static String link(GameInvitation invitation) {
    const configured = String.fromEnvironment('GAME_INVITE_BASE_URL');
    if (configured.isNotEmpty)
      return invitation.toUri(baseUri: Uri.parse(configured)).toString();
    // Hash links also work with a static host and the local preview server.
    if (kIsWeb)
      return invitation
          .toUri(
              baseUri: Uri.base.replace(fragment: '', query: ''),
              browserLink: true)
          .toString();
    return invitation.toUri().toString();
  }

  static Future<void> copy(GameInvitation invitation) =>
      Clipboard.setData(ClipboardData(text: link(invitation)));

  static Future<void> share(GameInvitation invitation,
          {String hostName = 'Your family'}) =>
      Share.share(
        '${invitation.playerName == null ? 'Come play' : '${invitation.playerName}, come play'} Daayakattai with $hostName. '
        'Tap this link / இந்த இணைப்பைத் தொடுங்கள்:\n${link(invitation)}',
        subject: 'Family Daayakattai invitation',
      );
}
