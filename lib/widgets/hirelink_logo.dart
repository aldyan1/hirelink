import 'package:flutter/material.dart';

const kHireLinkBlue = Color(0xFF1565C0);
const kHireLinkBlueL = Color(0xFF1E88E5);
const kHireLinkNavy = Color(0xFF0A1628);

/// Logo huruf H — sama dengan header beranda.
class HireLinkIcon extends StatelessWidget {
  final double size;

  const HireLinkIcon({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    final barWidth = size * 7 / 24;
    final radius = size * 2 / 24;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: barWidth,
            child: Container(
              decoration: BoxDecoration(
                color: kHireLinkBlueL,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: barWidth,
            child: Container(
              decoration: BoxDecoration(
                color: kHireLinkBlue,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
          Positioned(
            left: size * 5 / 24,
            right: size * 5 / 24,
            top: size * 10 / 24,
            height: size * 5 / 24,
            child: Container(color: Colors.blueAccent),
          ),
        ],
      ),
    );
  }
}

/// Logo H + teks hirelink — sama dengan header beranda.
class HireLinkLogo extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  final Color textColor;
  final bool showText;

  const HireLinkLogo({
    super.key,
    this.iconSize = 24,
    this.fontSize = 20,
    this.textColor = Colors.white,
    this.showText = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        HireLinkIcon(size: iconSize),
        if (showText) ...[
          SizedBox(width: iconSize * 8 / 24),
          Text(
            'hirelink',
            style: TextStyle(
              color: textColor,
              fontSize: fontSize,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// Gradient latar belakang penuh biru untuk splash, login, dan register.
BoxDecoration get hireLinkAuthDecoration => const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Color(0xFF061F5C),
          Color(0xFF0A3D91),
          Color(0xFF1260B5),
          Color(0xFF1E88E5),
          Color(0xFF1565C0),
        ],
        stops: [0.0, 0.25, 0.5, 0.75, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    );
