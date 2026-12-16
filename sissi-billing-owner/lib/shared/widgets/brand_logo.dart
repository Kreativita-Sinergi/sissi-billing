import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo Sissi (S + "sissi") untuk latar terang.
class BrandLogo extends StatelessWidget {
  const BrandLogo({this.height = 36, super.key});
  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/logo/sissi-logo.svg',
    height: height,
    semanticsLabel: 'Sissi',
  );
}
