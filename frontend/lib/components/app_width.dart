import 'package:flutter/material.dart';

/// Keeps the phone-first screens readable on tablets and desktop browsers:
/// on a wider window the app is centred at [maxWidth], and screens see that
/// width through [MediaQuery].
class AppWidth extends StatelessWidget {
  const AppWidth({super.key, required this.child, this.maxWidth = 720});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          height: media.size.height,
          child: MediaQuery(
            data: media.copyWith(size: Size(maxWidth, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
