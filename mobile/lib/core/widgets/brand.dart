import 'package:flutter/material.dart';

class RantauLogo extends StatelessWidget {
  const RantauLogo({super.key, this.height = 34});

  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/logo_rantau.png',
    height: height,
    semanticLabel: 'Rantau+',
  );
}

class RantauMascot extends StatelessWidget {
  const RantauMascot({super.key, this.width = 96});

  final double width;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/maskot.png',
    width: width,
    excludeFromSemantics: true,
  );
}
