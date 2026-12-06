import 'package:flutter/material.dart';

class BrickLogo extends StatelessWidget {
  const BrickLogo({super.key, this.size = 72});

  static const assetPath = 'lib/other/logo_mark.png';
  static const fullLogoAssetPath = 'lib/other/logo.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      ),
    );
  }
}

class BrickLockup extends StatelessWidget {
  const BrickLockup({super.key, this.centered = false, this.logoSize = 42});

  final bool centered;
  final double logoSize;

  @override
  Widget build(BuildContext context) {
    final children = [
      BrickLogo(size: logoSize),
      const SizedBox(width: 10),
      Text(
        'Brick',
        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
          fontSize: logoSize * .72,
          fontWeight: FontWeight.w700,
        ),
      ),
    ];

    return Row(
      mainAxisAlignment: centered
          ? MainAxisAlignment.center
          : MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: children,
    );
  }
}
