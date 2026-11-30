import 'package:flutter/material.dart';

/// Identitas visual Clipkeo yang digunakan secara konsisten di seluruh aplikasi.
class ClipkeoLogo extends StatelessWidget {
  const ClipkeoLogo({
    super.key,
    required this.markWidth,
    required this.markHeight,
    required this.fontSize,
    required this.textColor,
    this.spacing = 10,
    this.fontWeight = FontWeight.w800,
  });

  final double markWidth;
  final double markHeight;
  final double fontSize;
  final double spacing;
  final Color textColor;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/clipkeo_logo_mark.webp',
          width: markWidth,
          height: markHeight,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => Icon(
            Icons.bolt_rounded,
            color: const Color(0xFFC8FF00),
            size: markHeight,
          ),
        ),
        SizedBox(width: spacing),
        Text(
          'Clipkeo',
          style: TextStyle(
            color: textColor,
            fontSize: fontSize,
            fontWeight: fontWeight,
            letterSpacing: -0.7,
            height: 1,
          ),
        ),
      ],
    );
  }
}
