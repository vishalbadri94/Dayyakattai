# Remembered players and plain-text invitations

## Implemented behaviour

- The host opens Online → Prepare family invitations, adds a family member or types a name, and uses Copy link or the platform Share sheet.
- A personal URL contains a room identifier, an allocated player identifier, and an encoded display name. Copy copies just the ordinary URL. It can be pasted into any text message or messaging platform.
- On the first opening, the app saves the supplied player ID and name. If there is no supplied ID, it generates a random 128-bit internal ID. If there is no supplied or remembered name, one large name field is shown.
- Later invitations reuse the device's saved identity. They do not overwrite it with another person's ID or name. The invitation's assigned seat identifier remains separate in InviteJoinRequest.
- The remembered player appears in the ordinary Profiles screen and game setup. Editing that profile's name preserves its ID and updates the saved identity.
- Failed storage does not report success. The entry screen offers a retry. Normal menus do not wait for identity or deep-link storage.
- Cold-start URLs, app-link events, and browser route changes enter the invitation flow. Duplicate delivery of the same currently open invitation is ignored.

## URL formats

Canonical public shape:

```text
https://your-game.example/join?room=DAY123&player=player_opaque_id&name=Grandpa
```

The local/static web preview uses a hash route to avoid requiring a server-side rewrite:

```text
http://localhost:8765/#/join?room=DAY123&player=player_opaque_id&name=Grandpa
```

A link without name prompts only on the first visit. Legacy `https://dhayam.app/join?room=...`, `/join/ROOM`, and `dhayam://join?room=...` URI shapes are still parsed. Names, including Tamil and punctuation, are encoded as URL data.

## Code locations

- lib/services/game_invitation.dart — validated invitation data and URL codec.
- lib/services/player_identity_service.dart — identity persistence, ID generation, name updates, and serialized writes.
- lib/services/game_invitation_sharing.dart — plain URL generation, Copy, and generic Share.
- lib/screens/family_invitations_screen.dart — host invitation preparation.
- lib/screens/invitation_entry_screen.dart — automatic adoption, first-time name entry, and ready state.
- lib/main.dart — cold/warm incoming-link routing without a startup gate.

## What is not yet live

This completes local identity/name preparation and invitation entry. It does not connect different devices to a live game. The ready screen explicitly says live family play is not available. It does not simulate a joined player or an active connection.

Public sharing between devices needs a hosted HTTPS origin. Build with `--dart-define=GAME_INVITE_BASE_URL=https://your-game.example` to generate canonical `/join` URLs; configure that host to serve the Flutter app for `/join` paths. Without that setting, the web preview shares its current origin and cannot make localhost accessible on someone else's phone.

The repository currently has a web target. An installed native app also needs Android/iOS build targets and operating-system link association for the chosen public domain. URI parsing and event handling alone do not register an installed app with the operating system.

The existing multiplayer service and voice credentials remain unfinished. A session service must resolve rooms, validate invitations, bind the local player to the reserved seat, and synchronise gameplay. Names and player IDs inside a URL are identifiers, not authentication or permission to take a seat; a server must verify a real invitation before joining.

## Validation

Tests cover supplied/generated IDs, names asked once, persistence across service restarts, returning-player protection, concurrent deliveries, failed writes and retry, renaming without ID changes, Tamil/special-character URLs, malformed links, copied personal URLs, large text, and normal startup. Browser checks are in `scripts/browser_identity_check.py` and use isolated Chrome contexts without sending messages.

### Completed validation

The targeted regression suite passed 73 tests. The web release build succeeded. Real Chrome checks created and copied a personal URL, opened it in a fresh browser profile without a name form, preserved a returning identity when another invitation supplied a different name, handled an invitation while the app was already open, and remembered a manually entered first-time name after reload. No browser runtime exceptions were observed. Captures are in docs/captures/identity_*.png.
