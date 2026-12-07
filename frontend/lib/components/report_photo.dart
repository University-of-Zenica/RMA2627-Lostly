import 'package:flutter/material.dart';

class ReportPhoto extends StatelessWidget {
  const ReportPhoto({super.key, required this.url, required this.placeholder});

  final String? url;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    final value = url;
    if (value == null) return placeholder;
    if (value.startsWith('data:')) {
      try {
        final bytes = UriData.parse(value).contentAsBytes();
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => placeholder,
        );
      } on FormatException {
        return placeholder;
      }
    }
    return Image.network(
      value,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
