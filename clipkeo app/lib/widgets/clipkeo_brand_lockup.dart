import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Shared Clipkeo brand lockup used by app headers.
/// The same original SVG assets are used by the video splash screen.
class ClipkeoBrandLockup extends StatelessWidget {
  const ClipkeoBrandLockup({
    super.key,
    required this.markWidth,
    required this.markHeight,
    required this.wordmarkWidth,
    required this.wordmarkHeight,
    this.gap = 6,
  });

  final double markWidth;
  final double markHeight;
  final double wordmarkWidth;
  final double wordmarkHeight;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SvgPicture.asset(
          'assets/images/clipkeo_splash_mark.svg',
          width: markWidth,
          height: markHeight,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          semanticsLabel: 'Logo Clipkeo',
        ),
        SizedBox(width: gap),
        SvgPicture.asset(
          'assets/images/clipkeo_wordmark.svg',
          width: wordmarkWidth,
          height: wordmarkHeight,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          semanticsLabel: 'Clipkeo',
        ),
      ],
    );
  }
}
