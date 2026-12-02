import 'package:flutter/material.dart';

class PageSwitcher extends StatelessWidget {
  final Widget child;
  final int index;

  const PageSwitcher({
    super.key,
    required this.child,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    const pageBackground = Color(0xFF08090B);

    return ColoredBox(
      color: pageBackground,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 400),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) {
            return Stack(
              alignment: Alignment.topLeft,
              clipBehavior: Clip.hardEdge,
              children: <Widget>[
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            );
          },
          transitionBuilder: (Widget page, Animation<double> animation) {
            return ClipRect(
              child: FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.035, 0),
                    end: Offset.zero,
                  ).animate(animation),
                  child: page,
                ),
              ),
            );
          },
          child: ColoredBox(
            key: ValueKey<int>(index),
            color: pageBackground,
            child: child,
          ),
        ),
      ),
    );
  }
}
