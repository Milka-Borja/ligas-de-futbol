import 'package:flutter/material.dart';

bool _isSupportedImage(String? value) {
  if (value == null || value.trim().isEmpty) return false;
  final uri = Uri.tryParse(value.trim());
  return uri != null &&
      (uri.scheme == 'https' || uri.scheme == 'http') &&
      uri.host.isNotEmpty &&
      !uri.path.toLowerCase().endsWith('.svg');
}

class TeamCrestWidget extends StatelessWidget {
  const TeamCrestWidget({
    super.key,
    required this.url,
    this.size = 40,
    this.color,
  });

  final String? url;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => _RemoteLogo(
    url: url,
    size: size,
    icon: Icons.shield_outlined,
    color: color,
  );
}

class CompetitionLogoWidget extends StatelessWidget {
  const CompetitionLogoWidget({
    super.key,
    required this.url,
    this.fallbackUrl,
    this.size = 36,
    this.color,
  });

  final String? url;
  final String? fallbackUrl;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => _RemoteLogo(
    url: _isSupportedImage(url) ? url : fallbackUrl,
    size: size,
    icon: Icons.emoji_events_outlined,
    color: color,
  );
}

class _RemoteLogo extends StatelessWidget {
  const _RemoteLogo({
    required this.url,
    required this.size,
    required this.icon,
    this.color,
  });

  final String? url;
  final double size;
  final IconData icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      icon,
      size: size * .72,
      color: color ?? Theme.of(context).colorScheme.primary,
    );
    return SizedBox(
      width: size,
      height: size,
      child: _isSupportedImage(url)
          ? Image.network(
              url!.trim(),
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => fallback,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : fallback,
            )
          : fallback,
    );
  }
}
