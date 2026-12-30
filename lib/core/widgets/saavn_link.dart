import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Uri saavnSearch(String query) => Uri(
  scheme: 'https',
  host: 'www.jiosaavn.com',
  pathSegments: ['search', query.trim()],
);

Future<void> openSaavn(BuildContext context, String query) async {
  if (query.trim().isEmpty) return;
  try {
    if (await launchUrl(saavnSearch(query), mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // No browser or compatible application.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open JioSaavn on this device.')),
    );
  }
}
