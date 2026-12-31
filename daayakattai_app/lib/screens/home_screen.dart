import 'package:flutter/material.dart';
import 'game_setup_screen.dart';

/// The quiet front door to the family table. Match options live one step deeper.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _play(BuildContext context, {int style = 0}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Choose your game / ஆட்டம்')),
        body: SafeArea(child: GameSetupScreen(initialPlayStyle: style)),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final wide = constraints.maxWidth >= 850;
      final introduction = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('THE FAMILY TABLE',
              style: TextStyle(
                  color: Color(0xFFD8BB83), fontSize: 16, letterSpacing: 3)),
          const SizedBox(height: 24),
          const Text('தாயக்கட்டை',
              style: TextStyle(
                  fontSize: 36, height: 1.4, color: Color(0xFFF5EEDD))),
          const SizedBox(height: 12),
          const Text('A little strategy.\nA lot of togetherness.',
              style: TextStyle(
                  fontSize: 36,
                  height: 1.18,
                  fontFamily: 'Georgia',
                  color: Color(0xFFF5EEDD))),
          const SizedBox(height: 20),
          const Text(
              'An old favourite. A new family tradition.\nGather around, roll the sticks, and come home.',
              style: TextStyle(
                  fontSize: 18, height: 1.6, color: Color(0xFFB8C7BE))),
          const SizedBox(height: 30),
          FilledButton.icon(
            onPressed: () => _play(context),
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('விளையாடலாம் / Let’s play'),
          ),
          const SizedBox(height: 16),
          const Text('On one device • Against the computer • With family',
              style: TextStyle(
                  color: Color(0xFFB8C7BE), fontSize: 16, height: 1.5)),
        ],
      );
      return DecoratedBox(
        decoration: const BoxDecoration(
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF173C32), Color(0xFF0C211C)])),
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: Center(
                child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: Padding(
                padding: EdgeInsets.all(wide ? 56 : 24),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(children: [
                        Icon(Icons.spa_outlined,
                            color: Color(0xFFD8BB83), size: 30),
                        SizedBox(width: 12),
                        Text('DAAYAKATTAI',
                            style: TextStyle(
                                fontSize: 18,
                                letterSpacing: 3,
                                fontWeight: FontWeight.w600)),
                      ]),
                      SizedBox(height: wide ? 64 : 32),
                      if (wide)
                        Row(children: [
                          Expanded(child: introduction),
                          const SizedBox(width: 56),
                          const Expanded(child: _TableIllustration()),
                        ])
                      else ...[
                        introduction,
                        const SizedBox(height: 32),
                        const Center(
                            child: SizedBox(
                                width: 360, child: _TableIllustration())),
                      ],
                      const SizedBox(height: 32),
                      Wrap(spacing: 12, runSpacing: 12, children: [
                        _PlayOption(
                            icon: Icons.people_outline,
                            label: 'நேரில் / Pass & play',
                            onTap: () => _play(context)),
                        _PlayOption(
                            icon: Icons.smart_toy_outlined,
                            label: 'பயிற்சி / Practice',
                            onTap: () => _play(context, style: 1)),
                        _PlayOption(
                            icon: Icons.video_call_outlined,
                            label: 'குடும்பத்துடன் / Online',
                            onTap: () => _play(context, style: 2)),
                      ]),
                      const SizedBox(height: 40),
                      const Divider(color: Color(0xFF365449)),
                      const SizedBox(height: 20),
                      const Wrap(spacing: 36, runSpacing: 18, children: [
                        _Detail(Icons.people_outline, 'Made for generations',
                            'பெரியவர்களும் சிறியவர்களும்'),
                        _Detail(Icons.record_voice_over_outlined,
                            'A helping voice', 'தமிழ் & English'),
                        _Detail(Icons.home_outlined, 'Your family, your pace',
                            'Play together on one device'),
                      ]),
                    ]),
              ),
            )),
          )
        ]),
      );
    });
  }
}

class _Detail extends StatelessWidget {
  const _Detail(this.icon, this.title, this.subtitle);
  final IconData icon;
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: const Color(0xFFD8BB83), size: 28),
        const SizedBox(width: 12),
        Flexible(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 18)),
          Text(subtitle,
              style: const TextStyle(fontSize: 16, color: Color(0xFFB8C7BE))),
        ])),
      ]);
}

class _TableIllustration extends StatelessWidget {
  const _TableIllustration();
  @override
  Widget build(BuildContext context) => Semantics(
        image: true,
        label:
            'Traditional cross shaped board with four coloured playing pieces',
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF21483C),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: const Color(0xFF52705B)),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 40,
                  offset: Offset(0, 24))
            ],
          ),
          child: AspectRatio(
              aspectRatio: 1,
              child: GridView.builder(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 81,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 9, crossAxisSpacing: 2, mainAxisSpacing: 2),
                itemBuilder: (_, i) {
                  final row = i ~/ 9;
                  final col = i % 9;
                  final active =
                      (row >= 3 && row <= 5) || (col >= 3 && col <= 5);
                  final center = row == 4 && col == 4;
                  const pieces = {
                    13: Color(0xFFB9594B),
                    37: Color(0xFF699BCC),
                    43: Color(0xFFB697CD),
                    67: Color(0xFF75A780)
                  };
                  return Container(
                    decoration: BoxDecoration(
                        color: center
                            ? const Color(0xFFD8BB83)
                            : active
                                ? const Color(0xFFF0E4CA)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(3)),
                    child: center
                        ? const Icon(Icons.spa,
                            color: Color(0xFF21483C), size: 20)
                        : pieces.containsKey(i)
                            ? Center(
                                child: FractionallySizedBox(
                                    widthFactor: .65,
                                    heightFactor: .65,
                                    child: DecoratedBox(
                                        decoration: BoxDecoration(
                                            color: pieces[i],
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: Colors.white54,
                                                width: 2),
                                            boxShadow: const [
                                          BoxShadow(
                                              color: Colors.black26,
                                              blurRadius: 3,
                                              offset: Offset(1, 2))
                                        ]))))
                            : null,
                  );
                },
              )),
        ),
      );
}

class _PlayOption extends StatelessWidget {
  const _PlayOption(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
            minimumSize: const Size(64, 64),
            foregroundColor: const Color(0xFFF5EEDD),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            side: const BorderSide(color: Color(0xFF52705B)),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16))),
        onPressed: onTap,
        icon: Icon(icon, color: const Color(0xFFD8BB83)),
        label: Text(label, style: const TextStyle(fontSize: 18)),
      );
}
