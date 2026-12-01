import 'package:flutter/material.dart';

/// A question followed by a link, e.g. "Već imate račun? Prijavite se".
class LostlyLinkRow extends StatelessWidget {
  const LostlyLinkRow({
    super.key,
    required this.question,
    required this.linkText,
    required this.onPressed,
  });

  final String question;
  final String linkText;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(question),
        TextButton(onPressed: onPressed, child: Text(linkText)),
      ],
    );
  }
}
