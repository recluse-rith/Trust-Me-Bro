import 'dart:convert';

import 'package:flutter/material.dart';

class PhotoWidget extends StatelessWidget {
  const PhotoWidget({
    required this.photoUrl,
    this.photoB64,
    super.key,
  });

  final String? photoUrl;
  final String? photoB64;

  @override
  Widget build(BuildContext context) {
    if (photoB64 != null && photoB64!.isNotEmpty) {
      try {
        return ClipOval(
          child: Image.memory(
            base64Decode(photoB64!),
            fit: BoxFit.cover, width: 120, height: 120,
          ),
        );
      } catch (_) {}
    }
    if (photoUrl != null && photoUrl!.trim().isNotEmpty) {
      return ClipOval(
        child: Image.network(photoUrl!.trim(),
            fit: BoxFit.cover, width: 120, height: 120,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 48)),
      );
    }
    return Icon(Icons.person, size: 48,
        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4));
  }
}
