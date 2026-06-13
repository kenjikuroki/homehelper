import 'package:flutter/material.dart';

/// 大画面（iPad等）でコンテンツが横に広がりすぎるのを防ぐためのレスポンシブコンテナ
class ResponsiveCenter extends StatelessWidget {
  const ResponsiveCenter({
    super.key,
    this.maxWidth = 650,
    this.padding = EdgeInsets.zero,
    required this.child,
  });

  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
