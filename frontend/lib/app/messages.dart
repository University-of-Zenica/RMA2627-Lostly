import 'package:flutter/material.dart';

extension ShowMessage on BuildContext {
  /// Shows [message] in a snackbar at the bottom of the screen.
  void showMessage(String message) =>
      ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(message)));
}
