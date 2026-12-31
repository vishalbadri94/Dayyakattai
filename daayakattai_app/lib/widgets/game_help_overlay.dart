import 'package:flutter/material.dart';

/// A dismissible full-screen overlay that explains the rules of Daayakattai
/// in both Tamil and English. Designed for elderly users: large text,
/// high-contrast colors, and simple icon cues for each rule.
///
/// Dismiss by tapping the close (X) button or anywhere outside the card.
class GameHelpOverlay extends StatelessWidget {
  final VoidCallback onDismiss;

  const GameHelpOverlay({super.key, required this.onDismiss});

  static const Color _darkRed = Color(0xFF102A23);
  static const Color _cardColor = Color(0xFF21483C);
  static const Color _gold = Color(0xFFD8BB83);
  static const Color _ivory = Color(0xFFF1E4C4);

  Color get _dimText => _ivory.withValues(alpha: 0.7);

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Tapping outside the card dismisses the overlay.
        onTap: onDismiss,
        child: Container(
          color: _darkRed.withValues(alpha: 0.92),
          child: SafeArea(
            child: Center(
              child: GestureDetector(
                // Absorb taps on the card itself so it doesn't dismiss.
                onTap: () {},
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    decoration: BoxDecoration(
                      color: _cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _gold, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildRuleSection(
                                  icon: Icons.casino,
                                  tamilTitle: 'தாயம்',
                                  englishTitle: 'Dice',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'இரண்டு நான்கு பக்க தாயக்குச்சிகள், மதிப்புகள் சேர்ந்து: 1, 2, 3, 4, 5, 6, அல்லது 12',
                                      english:
                                          'Two 4-sided sticks, values combine to: 1, 2, 3, 4, 5, 6, or 12',
                                    ),
                                    _RulePoint(
                                      tamil:
                                          '1, 5, 6, 12 வந்தால் மறுபடி எறியலாம்',
                                      english: 'Bonus roll on: 1, 5, 6, 12',
                                    ),
                                  ],
                                ),
                                _buildDivider(),
                                _buildRuleSection(
                                  icon: Icons.login,
                                  tamilTitle: 'காய் இறக்குதல்',
                                  englishTitle: 'Deploy',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'தாயம் (1) வந்தால் மட்டுமே புதிய காயை பலகையில் இறக்கலாம்',
                                      english:
                                          'Only a 1 (Dhayam) brings a new coin onto the board',
                                    ),
                                    _RulePoint(
                                      tamil:
                                          'காய்கள் உங்கள் நிற வாசலில் தொடங்கும்',
                                      english:
                                          'Pieces start at your colored gate',
                                    ),
                                  ],
                                ),
                                _buildDivider(),
                                _buildRuleSection(
                                  icon: Icons.arrow_forward,
                                  tamilTitle: 'நகர்வு',
                                  englishTitle: 'Movement',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'காய்கள் வெளிப்புற பாதையில் வலஞ்சுழியாக நகரும்',
                                      english:
                                          'Pieces move clockwise around the outer track',
                                    ),
                                    _RulePoint(
                                      tamil: 'ஒளிரும் காயை தொட்டு நகர்த்தவும்',
                                      english:
                                          'Tap a highlighted piece to move it',
                                    ),
                                  ],
                                ),
                                _buildDivider(),
                                _buildRuleSection(
                                  icon: Icons.content_cut,
                                  tamilTitle: 'வெட்டு',
                                  englishTitle: 'Capture',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'எதிரி காயின் மேல் இறங்கி அதை வீட்டிற்கு அனுப்பவும்',
                                      english:
                                          'Land on an enemy piece to send it home',
                                    ),
                                    _RulePoint(
                                      tamil:
                                          'உள் பாதைக்குள் நுழைய குறைந்தது ஒரு முறை வெட்ட வேண்டும்',
                                      english:
                                          'You must capture at least once to enter the inner track',
                                    ),
                                  ],
                                ),
                                _buildDivider(),
                                _buildRuleSection(
                                  icon: Icons.groups,
                                  tamilTitle: 'ஜோடு',
                                  englishTitle: 'Pairs',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'ஒரே கட்டத்தில் உங்கள் இரண்டு காய்கள் இருந்தால் அது ஜோடி',
                                      english:
                                          'Two of your pieces on the same cell form a pair',
                                    ),
                                    _RulePoint(
                                      tamil:
                                          'ஜோடிகள் எதிரி காய்கள் கடந்து செல்வதை தடுக்கும்',
                                      english:
                                          'Pairs block enemy pieces from passing',
                                    ),
                                  ],
                                ),
                                _buildDivider(),
                                _buildRuleSection(
                                  icon: Icons.emoji_events,
                                  tamilTitle: 'வெற்றி',
                                  englishTitle: 'Victory',
                                  points: const [
                                    _RulePoint(
                                      tamil:
                                          'முதலில் அனைத்து காய்களையும் பலகை முழுவதும் நகர்த்தி வீடு சேர்ப்பவரே வெற்றியாளர்!',
                                      english:
                                          'First player to move all pieces around the board and home wins!',
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: _gold.withValues(alpha: 0.4), width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.menu_book, color: _gold, size: 26),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'விளையாட்டு விதிகள் / Game Rules',
              style: TextStyle(
                color: _gold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close, color: _ivory, size: 28),
            tooltip: 'மூடு / Close',
            style: IconButton.styleFrom(
              backgroundColor: _darkRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: _gold.withValues(alpha: 0.6), width: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Divider(
          color: _gold.withValues(alpha: 0.25), height: 1, thickness: 1),
    );
  }

  Widget _buildRuleSection({
    required IconData icon,
    required String tamilTitle,
    required String englishTitle,
    required List<_RulePoint> points,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _darkRed,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _gold, width: 1.2),
              ),
              child: Icon(icon, color: _gold, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tamilTitle,
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    englishTitle,
                    style: TextStyle(
                      color: _dimText,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...points.map(
          (p) => Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(Icons.circle, color: _gold, size: 8),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.tamil,
                        style: const TextStyle(
                          color: _ivory,
                          fontSize: 16,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        p.english,
                        style: TextStyle(
                          color: _dimText,
                          fontSize: 16,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A single rule bullet, shown in Tamil first and English below it.
class _RulePoint {
  final String tamil;
  final String english;

  const _RulePoint({required this.tamil, required this.english});
}
