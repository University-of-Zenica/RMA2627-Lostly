import 'package:flutter/material.dart';

import 'profile_surface.dart';

class SkeletonReportCard extends StatelessWidget {
  const SkeletonReportCard({super.key});

  @override
  Widget build(BuildContext context) => ProfileSurface(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E5E8),
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SkeletonLine(width: 74, height: 16),
                const SizedBox(height: 9),
                _SkeletonLine(width: 142, height: 17),
                const SizedBox(height: 8),
                _SkeletonLine(width: 108, height: 14),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: const Color(0xFFE2E5E8),
      borderRadius: BorderRadius.circular(8),
    ),
  );
}
