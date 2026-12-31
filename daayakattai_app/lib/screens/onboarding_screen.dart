import 'package:flutter/material.dart';
import '../services/daayakattai_storage_service.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final TextEditingController _nameController = TextEditingController();

  static const Color _darkRed = Color(0xFF0C211C);
  static const Color _gold = Color(0xFFD8BB83);

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  void _skipOnboarding() {
    _playNow();
  }

  Future<void> _playNow() async {
    final name = _nameController.text.trim();
    if (name.isNotEmpty) {
      final profiles = await DaayakattaiStorageService.getProfiles();
      if (profiles.isEmpty) {
        await DaayakattaiStorageService.saveProfile(PlayerProfile(
          id: 'self',
          name: name,
          colorHex: '0xFFC62828',
          avatarKey: '👤',
        ));
      }
    }
    await DaayakattaiStorageService.setOnboardingComplete();
    if (!mounted) return;
    Navigator.pushReplacementNamed(context, '/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkRed,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.4,
            colors: [Color(0xFF21483C), Color(0xFF0C211C), Color(0xFF081A16)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Skip button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, right: 16),
                  child: TextButton(
                    onPressed: _skipOnboarding,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 12),
                    ),
                    child: const Text(
                      'தவிர் / Skip',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
              // PageView
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  children: [
                    _WelcomePage(onNext: _nextPage),
                    _HowToPlayPage(onNext: _nextPage),
                    _GetStartedPage(
                      nameController: _nameController,
                      onPlayNow: _playNow,
                    ),
                  ],
                ),
              ),
              // Dot indicators + Next button
              Padding(
                padding: const EdgeInsets.only(bottom: 24, left: 24, right: 24),
                child: Row(
                  children: [
                    // Dots
                    Expanded(
                      child: Row(
                        children: List.generate(
                          3,
                          (index) => AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 5),
                            width: _currentPage == index ? 28 : 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: _currentPage == index
                                  ? _gold
                                  : Colors.grey.shade700,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Next arrow (pages 0-1 only)
                    if (_currentPage < 2)
                      GestureDetector(
                        onTap: _nextPage,
                        child: Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _gold,
                            boxShadow: [
                              BoxShadow(
                                color: _gold.withValues(alpha: 0.3),
                                blurRadius: 12,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFF102A23),
                            size: 28,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Page 1: Welcome — warm family-oriented greeting
class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Decorative border frame around title
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFFD8BB83).withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
            child: const Text(
              'தாயக்கட்டை',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: Color(0xFFD8BB83),
                letterSpacing: 2,
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'DAAYAKATTAI',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: Color(0xFFD8BB83),
              letterSpacing: 4,
            ),
          ),
          const SizedBox(height: 32),
          // Chaupat board illustration
          CustomPaint(
            size: const Size(220, 220),
            painter: _ChaupatBoardPainter(),
          ),
          const SizedBox(height: 32),
          const Text(
            'குடும்பத்தை இணைக்கும் விளையாட்டு',
            style: TextStyle(
              fontSize: 20,
              color: Color(0xFFF1E4C4),
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'A game that connects generations',
            style: TextStyle(
              fontSize: 17,
              color: const Color(0xFFF1E4C4).withValues(alpha: 0.7),
              fontStyle: FontStyle.italic,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            '👴 👵 ❤️ 👦 👧',
            style: TextStyle(
              fontSize: 28,
              color: const Color(0xFFF1E4C4).withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// Chaupat cross-shaped board illustration (matches actual game board)
class _ChaupatBoardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double unit = size.width / 7;
    final gold = const Color(0xFFD8BB83);
    final darkWood = const Color(0xFF102A23);
    final lightCell = const Color(0xFFFAF5EC).withValues(alpha: 0.15);

    // Draw the cross shape (3 cells wide arms)
    final crossPaint = Paint()..color = darkWood;
    final borderPaint = Paint()
      ..color = gold.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Center square (2x2 cells centered)
    final centerRect = Rect.fromLTWH(unit * 2, unit * 2, unit * 3, unit * 3);
    canvas.drawRRect(
      RRect.fromRectAndRadius(centerRect, const Radius.circular(2)),
      crossPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(centerRect, const Radius.circular(2)),
      borderPaint,
    );

    // Four arms
    // Top arm
    final topArm = Rect.fromLTWH(unit * 2, 0, unit * 3, unit * 2);
    canvas.drawRect(topArm, crossPaint);
    canvas.drawRect(topArm, borderPaint);
    // Bottom arm
    final bottomArm = Rect.fromLTWH(unit * 2, unit * 5, unit * 3, unit * 2);
    canvas.drawRect(bottomArm, crossPaint);
    canvas.drawRect(bottomArm, borderPaint);
    // Left arm
    final leftArm = Rect.fromLTWH(0, unit * 2, unit * 2, unit * 3);
    canvas.drawRect(leftArm, crossPaint);
    canvas.drawRect(leftArm, borderPaint);
    // Right arm
    final rightArm = Rect.fromLTWH(unit * 5, unit * 2, unit * 2, unit * 3);
    canvas.drawRect(rightArm, crossPaint);
    canvas.drawRect(rightArm, borderPaint);

    // Grid lines inside arms
    final gridPaint = Paint()
      ..color = gold.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (int i = 0; i <= 7; i++) {
      // Vertical lines through cross
      if (i >= 2 && i <= 5) {
        canvas.drawLine(
            Offset(unit * i, 0), Offset(unit * i, size.height), gridPaint);
        canvas.drawLine(
            Offset(0, unit * i), Offset(size.width, unit * i), gridPaint);
      }
    }

    // Draw cell highlights on the cross
    final cellPaint = Paint()..color = lightCell;
    for (int r = 0; r < 7; r++) {
      for (int c = 0; c < 7; c++) {
        final bool inCross = (r >= 2 && r <= 4) || (c >= 2 && c <= 4);
        if (!inCross) continue;
        if ((r + c) % 2 == 0) {
          canvas.drawRect(
              Rect.fromLTWH(c * unit, r * unit, unit, unit), cellPaint);
        }
      }
    }

    // Corner home areas with team colors
    final teamColors = [
      const Color(0xFFC62828).withValues(alpha: 0.4), // Red
      const Color(0xFF1565C0).withValues(alpha: 0.4), // Blue
      const Color(0xFF2E7D32).withValues(alpha: 0.4), // Green
      const Color(0xFF7B1FA2).withValues(alpha: 0.4), // Purple
    ];
    final cornerPositions = [
      Rect.fromLTWH(0, 0, unit * 2, unit * 2),
      Rect.fromLTWH(unit * 5, 0, unit * 2, unit * 2),
      Rect.fromLTWH(unit * 5, unit * 5, unit * 2, unit * 2),
      Rect.fromLTWH(0, unit * 5, unit * 2, unit * 2),
    ];
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(cornerPositions[i], const Radius.circular(4)),
        Paint()..color = teamColors[i],
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(cornerPositions[i], const Radius.circular(4)),
        Paint()
          ..color = gold.withValues(alpha: 0.3)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      // Draw marble dots
      final cx = cornerPositions[i].center.dx;
      final cy = cornerPositions[i].center.dy;
      final marblePaint = Paint()..color = teamColors[i].withValues(alpha: 0.8);
      canvas.drawCircle(
          Offset(cx - unit * 0.3, cy - unit * 0.3), unit * 0.18, marblePaint);
      canvas.drawCircle(
          Offset(cx + unit * 0.3, cy - unit * 0.3), unit * 0.18, marblePaint);
      canvas.drawCircle(
          Offset(cx - unit * 0.3, cy + unit * 0.3), unit * 0.18, marblePaint);
      canvas.drawCircle(
          Offset(cx + unit * 0.3, cy + unit * 0.3), unit * 0.18, marblePaint);
    }

    // Center golden diamond
    final centerX = size.width / 2;
    final centerY = size.height / 2;
    final diamondPath = Path()
      ..moveTo(centerX, centerY - unit * 0.6)
      ..lineTo(centerX + unit * 0.6, centerY)
      ..lineTo(centerX, centerY + unit * 0.6)
      ..lineTo(centerX - unit * 0.6, centerY)
      ..close();
    canvas.drawPath(diamondPath, Paint()..color = gold.withValues(alpha: 0.5));
    canvas.drawPath(
      diamondPath,
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Outer border glow
    final outerBorder = Paint()
      ..color = gold.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), outerBorder);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Page 2: How to Play — with Tamil + English rules
class _HowToPlayPage extends StatelessWidget {
  final VoidCallback onNext;
  const _HowToPlayPage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    final rules = [
      {
        'icon': Icons.casino,
        'tamil': 'தாயம் உருட்டுங்கள் (1, 5, 6, 12 = போனஸ்)',
        'english': 'Roll dice sticks (1, 5, 6, 12 = bonus roll)',
      },
      {
        'icon': Icons.login,
        'tamil': 'தாயம் (1) வந்தால் மட்டுமே காய் இறக்கலாம்',
        'english': 'Only a 1 (Dhayam) brings a coin out',
      },
      {
        'icon': Icons.people,
        'tamil': 'ஜோடு (இரட்டை) எதிரியை தடுக்கும்',
        'english': 'Pairs (Jodu) block enemy pieces',
      },
      {
        'icon': Icons.flash_on,
        'tamil': 'வெட்டு — எதிரி காயை வெட்டுங்கள்',
        'english': 'Vettu — capture enemy pieces',
      },
      {
        'icon': Icons.emoji_events,
        'tamil': 'எல்லா காய்களையும் முடிப்பவர் வெற்றி!',
        'english': 'First to finish all pieces wins!',
      },
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          const SizedBox(height: 20),
          const Text(
            'விளையாடுவது எப்படி',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD8BB83),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'How to Play',
            style: TextStyle(
              fontSize: 18,
              color: const Color(0xFFD8BB83).withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
              letterSpacing: 1,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ...rules.map((rule) => _RuleCard(
                icon: rule['icon'] as IconData,
                tamilText: rule['tamil'] as String,
                englishText: rule['english'] as String,
              )),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

// Rule card with both Tamil and English
class _RuleCard extends StatelessWidget {
  final IconData icon;
  final String tamilText;
  final String englishText;

  const _RuleCard({
    required this.icon,
    required this.tamilText,
    required this.englishText,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF21483C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFD8BB83).withValues(alpha: 0.4),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFD8BB83).withValues(alpha: 0.15),
            ),
            child: Icon(icon, color: const Color(0xFFD8BB83), size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tamilText,
                  style: const TextStyle(
                    color: Color(0xFFF1E4C4),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  englishText,
                  style: TextStyle(
                    color: const Color(0xFFF1E4C4).withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Page 3: Get Started — warm welcome with name input
class _GetStartedPage extends StatelessWidget {
  final TextEditingController nameController;
  final VoidCallback onPlayNow;

  const _GetStartedPage({
    required this.nameController,
    required this.onPlayNow,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          const SizedBox(height: 40),
          const Text(
            'வருக! வருக!',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Color(0xFFD8BB83),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Welcome to the family!',
            style: TextStyle(
              fontSize: 18,
              color: const Color(0xFFD8BB83).withValues(alpha: 0.8),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),
          // Name input
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'உங்கள் பெயர் / Your Name',
              style: TextStyle(
                color: Color(0xFFF1E4C4),
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: nameController,
            style: const TextStyle(
              color: Color(0xFFF1E4C4),
              fontSize: 20,
            ),
            decoration: InputDecoration(
              hintText: 'பெயர் உள்ளிடவும் / Enter name',
              hintStyle: TextStyle(
                color: const Color(0xFFF1E4C4).withValues(alpha: 0.4),
                fontSize: 18,
              ),
              prefixIcon: const Icon(
                Icons.person_outline,
                color: Color(0xFFD8BB83),
                size: 28,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFFD8BB83),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFFD8BB83),
                  width: 2.5,
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 18,
              ),
            ),
          ),
          const SizedBox(height: 36),
          // Play Now button — large and accessible
          SizedBox(
            width: double.infinity,
            height: 60,
            child: ElevatedButton(
              onPressed: onPlayNow,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD8BB83),
                foregroundColor: const Color(0xFF102A23),
                elevation: 6,
                shadowColor: const Color(0xFFD8BB83).withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.play_arrow_rounded, size: 30),
                  SizedBox(width: 8),
                  Text(
                    'விளையாடலாம்! / Play Now',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Family message
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF21483C),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFD8BB83).withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                const Text('🏠', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'தாத்தா பாட்டியுடன் விளையாடுங்கள்!\nPlay with your grandparents!',
                    style: TextStyle(
                      color: const Color(0xFFF1E4C4).withValues(alpha: 0.7),
                      fontSize: 15,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
