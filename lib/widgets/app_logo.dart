import 'package:flutter/material.dart';

enum LogoStyle { book, monogram, wave }

class AppLogo extends StatelessWidget {
  final double size;
  final bool showText;
  final LogoStyle style;

  // Change "LogoStyle.wave" to LogoStyle.book or LogoStyle.monogram to switch
  const AppLogo({
    super.key,
    this.size = 40,
    this.showText = true,
    this.style = LogoStyle.wave,
  });

  Widget _mark(ColorScheme scheme) {
    switch (style) {
      case LogoStyle.monogram:
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration:
              BoxDecoration(shape: BoxShape.circle, color: scheme.primary),
          child: Text('FF',
              style: TextStyle(
                  color: scheme.onPrimary,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.4,
                  letterSpacing: -1)),
        );

      case LogoStyle.wave:
        // Uses your logo image: assets/images/focusflow_logo.png
        return ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.3),
          child: Image.asset(
            'assets/images/focusflow_logo.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            // If the image file is missing, show a simple icon instead
            errorBuilder: (_, __, ___) => Container(
              width: size,
              height: size,
              color: scheme.primary,
              child: Icon(Icons.auto_stories,
                  size: size * 0.55, color: scheme.onPrimary),
            ),
          ),
        );

      case LogoStyle.book:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(size * 0.3),
          ),
          child: Icon(Icons.auto_stories,
              size: size * 0.55, color: scheme.onPrimary),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mark = _mark(scheme);

    if (!showText) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.3),
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: 'Focus',
                style: TextStyle(
                    fontWeight: FontWeight.w800, color: scheme.onSurface)),
            TextSpan(
                text: 'Flow',
                style: TextStyle(
                    fontWeight: FontWeight.w400, color: scheme.tertiary)),
          ]),
          style: TextStyle(fontSize: size * 0.55),
        ),
      ],
    );
  }
}