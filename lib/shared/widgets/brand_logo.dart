import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Logo Sissi (S + "sissi") versi teks putih untuk latar gelap.
class BrandLogo extends StatelessWidget {
  const BrandLogo({this.height = 48, super.key});
  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/logo/sissi-logo-light.svg',
    height: height,
    semanticsLabel: 'Sissi',
  );
}

/// Tanda "S" oranye saja.
class BrandMark extends StatelessWidget {
  const BrandMark({this.size = 64, super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/logo/sissi-mark.svg',
    width: size,
    height: size,
  );
}
