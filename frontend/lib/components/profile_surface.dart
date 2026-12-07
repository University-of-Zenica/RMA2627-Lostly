import 'dart:convert';

import 'package:flutter/material.dart';

import '../theme/colors.dart';

const profileMuted = Color(0xFF4B525C);
const profileCanvas = Color(0xFFECEEF0);
const profileDivider = Color(0xFFE0E3E5);
const profileMint = Color(0xFFD1EAE2);
const profileShadow = [
  BoxShadow(color: Color(0x19000000), blurRadius: 5, offset: Offset(0, 2)),
];

AppBar profileAppBar(String title, {List<Widget>? actions}) => AppBar(
  leading: const BackButton(),
  leadingWidth: 56,
  titleSpacing: 8,
  title: Text(
    title,
    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
  ),
  actions: actions,
);

class ProfileSurface extends StatelessWidget {
  const ProfileSurface({super.key, required this.child, this.radius = 18});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: shape, boxShadow: profileShadow),
      child: Material(
        color: context.isDark
            ? Theme.of(context).colorScheme.surfaceContainer
            : Colors.white,
        borderRadius: shape,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

extension LostlySurfaceColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get pageCanvas =>
      isDark ? Theme.of(this).colorScheme.surface : profileCanvas;
  Color get panelColor =>
      isDark ? Theme.of(this).colorScheme.surfaceContainer : Colors.white;
  Color get panelText => Theme.of(this).colorScheme.onSurface;
  Color get panelMuted =>
      isDark ? Theme.of(this).colorScheme.onSurfaceVariant : profileMuted;
  Color get panelOutline =>
      isDark ? Theme.of(this).colorScheme.outlineVariant : profileDivider;
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.name, this.image});

  final String name;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .where((word) => word.isNotEmpty)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    return CircleAvatar(
      radius: 44,
      backgroundColor: const Color(0xFFE8D5B5),
      foregroundImage: image,
      child: Text(
        initials,
        style: const TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: Color(0xFF583C0D),
        ),
      ),
    );
  }
}

ImageProvider? profileAvatarImage(String? avatar) {
  if (avatar == null) return null;
  try {
    return MemoryImage(base64Decode(avatar));
  } on FormatException {
    return null;
  }
}

ButtonStyle profileButtonStyle({
  Color? background,
  Color foreground = LostlyColors.graphite,
}) => FilledButton.styleFrom(
  backgroundColor: background,
  foregroundColor: foreground,
  minimumSize: const Size.fromHeight(56),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
);
