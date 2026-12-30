import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  static const _background = Color(0xFF100F17);
  static const _accent = Color(0xFFD7C1FA);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: LayoutBuilder(
        builder: (context, viewport) {
          final wide = viewport.maxWidth >= 850;
          final horizontalPadding = wide
              ? (viewport.maxWidth * 0.07).clamp(40.0, 128.0)
              : 24.0;

          return Stack(
            fit: StackFit.expand,
            children: [
              _artwork(wide: wide),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, safeArea) {
                    const topPadding = 24.0;
                    const bottomPadding = 32.0;
                    return SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        horizontalPadding,
                        topPadding,
                        horizontalPadding,
                        bottomPadding,
                      ),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(
                            0,
                            safeArea.maxHeight - topPadding - bottomPadding,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _wordmark,
                            Padding(
                              padding: const EdgeInsets.only(top: 32),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: wide
                                      ? math.min(viewport.maxWidth * 0.44, 580)
                                      : 520,
                                ),
                                child: _intro(context, wide: wide),
                              ),
                            ),
                            if (wide) const SizedBox(height: 39),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  static const _wordmark = Row(
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF282036),
          borderRadius: BorderRadius.all(Radius.circular(13)),
        ),
        child: Padding(
          padding: EdgeInsets.all(9),
          child: Icon(Icons.auto_awesome, size: 21, color: _accent),
        ),
      ),
      SizedBox(width: 12),
      Text(
        'peaknik',
        style: TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.8,
        ),
      ),
    ],
  );

  Widget _artwork({required bool wide}) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/twilight-village.png',
          fit: BoxFit.cover,
          alignment: const Alignment(0.22, -0.65),
          excludeFromSemantics: true,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: wide
                ? const LinearGradient(
                    colors: [
                      _background,
                      Color(0xED100F17),
                      Color(0xB3100F17),
                      Color(0x22100F17),
                    ],
                    stops: [0, 0.25, 0.47, 1],
                  )
                : const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xB3100F17),
                      Color(0x19100F17),
                      Color(0xE6100F17),
                      _background,
                    ],
                    stops: [0, 0.26, 0.66, 1],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _intro(BuildContext context, {required bool wide}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            const TextSpan(
              text: 'Find your next ',
              children: [
                TextSpan(
                  text: 'favorite anime.',
                  style: TextStyle(color: _accent),
                ),
              ],
            ),
            style: TextStyle(
              color: const Color(0xFFF8F3FF),
              fontSize: wide ? 62 : 42,
              height: 1.02,
              fontWeight: FontWeight.w800,
              letterSpacing: wide ? -3 : -1.7,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'From quiet slice of life to big adventures, find a story for whatever mood you’re in.',
          style: TextStyle(
            color: Color(0xFFC3B9CE),
            fontSize: 16,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 30),
        FilledButton(
          onPressed: () {
            Navigator.of(context).pushNamed('/home');
          },
          style: FilledButton.styleFrom(
            backgroundColor: _accent,
            foregroundColor: const Color(0xFF241632),
            minimumSize: Size(wide ? 0 : double.infinity, 54),
            padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 15),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text('Explore anime', textAlign: TextAlign.center),
              ),
              SizedBox(width: 12),
              Icon(Icons.arrow_forward_rounded, size: 19),
            ],
          ),
        ),
      ],
    );
  }
}
