import 'package:flutter/material.dart';

import '../app/language.dart';
import 'profile_surface.dart';

class CommunityContent extends StatelessWidget {
  const CommunityContent({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );
}

class CommunityTabs extends StatelessWidget {
  const CommunityTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (final (index, label) in labels.indexed)
            Expanded(
              child: Semantics(
                selected: selected == index,
                button: true,
                child: Material(
                  color: selected == index
                      ? context.panelColor
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onChanged(index),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: context.panelText,
                          fontWeight: selected == index
                              ? FontWeight.w700
                              : FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class CommunityCategoryIcon extends StatelessWidget {
  const CommunityCategoryIcon({
    super.key,
    required this.category,
    this.size = 54,
  });

  final String category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: switch (category) {
        'school' || 'university' => const Color(0xFFD3DEE5),
        'concert' => const Color(0xFFE0D9EA),
        'travel' => const Color(0xFFDCE5D3),
        _ => const Color(0xFFE7E0D5),
      },
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(
      communityCategoryIcon(category),
      color: const Color(0xFF536673),
      size: size * .5,
    ),
  );
}

IconData communityCategoryIcon(String category) => switch (category) {
  'school' => Icons.school_outlined,
  'university' => Icons.account_balance_outlined,
  'concert' => Icons.music_note,
  'travel' => Icons.hiking,
  _ => Icons.category_outlined,
};

String communityCategoryName(BuildContext context, String category) =>
    switch (category) {
      'school' => context.tr('Škola', 'School'),
      'university' => context.tr('Fakultet', 'University'),
      'concert' => context.tr('Koncert', 'Concert'),
      'travel' => context.tr('Putovanje', 'Travel'),
      _ => context.tr('Ostalo', 'Other'),
    };

/// A date in the user's locale, e.g. 18.12.2026.
String shortDate(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatShortDate(date.toLocal());
