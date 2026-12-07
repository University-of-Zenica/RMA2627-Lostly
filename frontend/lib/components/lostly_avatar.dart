import 'package:flutter/material.dart';

import '../theme/colors.dart';

/// Krug s prvim slovom imena.
class LostlyAvatar extends StatelessWidget {
  const LostlyAvatar({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: 24,
    backgroundColor: LostlyColors.itemIcon,
    foregroundColor: LostlyColors.graphite,
    child: Text(name[0], style: const TextStyle(fontWeight: FontWeight.w700)),
  );
}
