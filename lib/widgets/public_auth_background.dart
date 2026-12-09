import 'package:flutter/material.dart';
import '../services/branding_service.dart';

class PublicAuthBackground extends StatefulWidget {
  const PublicAuthBackground({super.key, required this.child, this.tint});
  final Widget child;
  final Color? tint;

  @override
  State<PublicAuthBackground> createState() => _PublicAuthBackgroundState();
}

class _PublicAuthBackgroundState extends State<PublicAuthBackground> {
  late final String _url = BrandingService.authBackgroundUrl();

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    Image.network(_url, fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const SizedBox.shrink()),
    ColoredBox(color: (widget.tint ?? Theme.of(context).scaffoldBackgroundColor).withValues(alpha: 0.42)),
    widget.child,
  ]);
}
