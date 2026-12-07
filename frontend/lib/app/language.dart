import 'package:flutter/widgets.dart';

class LostlyLanguageScope extends InheritedWidget {
  const LostlyLanguageScope({
    super.key,
    required this.language,
    required super.child,
  });

  final String language;

  @override
  bool updateShouldNotify(LostlyLanguageScope oldWidget) =>
      language != oldWidget.language;
}

extension LostlyLanguage on BuildContext {
  String categoryLabel(String value) => tr(
    value,
    const {
          'Novčanici i torbe': 'Wallets and bags',
          'Ključevi': 'Keys',
          'Telefoni i elektronika': 'Phones and electronics',
          'Dokumenti': 'Documents',
          'Nakit': 'Jewellery',
          'Odjeća': 'Clothing',
          'Ostalo': 'Other',
        }[value] ??
        value,
  );

  String tr(String bosnian, String english) =>
      dependOnInheritedWidgetOfExactType<LostlyLanguageScope>()?.language ==
          'en'
      ? english
      : bosnian;
}

class LocalizedText extends StatelessWidget {
  const LocalizedText(
    this.bosnian,
    this.english, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });

  final String bosnian;
  final String english;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => Text(
    context.tr(bosnian, english),
    style: style,
    textAlign: textAlign,
    maxLines: maxLines,
    overflow: overflow,
  );
}
