import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

class MapsService {
  /// Opens Google Maps searching for [query] near current location.
  /// Falls back gracefully if Google Maps isn't installed.
  Future<void> navigateTo(String query) async {
    // Try Google Maps app intent first
    final googleMapsUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    final geoUri = Uri.parse('geo:0,0?q=${Uri.encodeComponent(query)}');

    // Try geo: scheme (works with any map app — Google Maps, HERE, etc.)
    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri, mode: LaunchMode.externalApplication);
      return;
    }
    // Try Google Maps web URL (opens in browser or Google Maps app)
    if (await canLaunchUrl(googleMapsUri)) {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication);
      return;
    }
    // Last resort: open in external browser
    try {
      await launchUrl(googleMapsUri, mode: LaunchMode.externalNonBrowserApplication);
    } catch (e) {
      debugPrint('MapsService.navigateTo: could not open maps for "$query": $e');
      // Do NOT throw — silently fail so the app doesn't crash
    }
  }

  /// Opens Google Maps centred on [lat],[lng].
  Future<void> openMapAt(double lat, double lng) async {
    // geo: URI works with Google Maps, HERE, OsmAnd, etc.
    final geoUri = Uri.parse('geo:$lat,$lng?q=$lat,$lng');
    final webUri = Uri.parse(
        'https://www.google.com/maps/search/?api=1&query=$lat,$lng');

    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri, mode: LaunchMode.externalApplication);
      return;
    }
    if (await canLaunchUrl(webUri)) {
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
      return;
    }
    try {
      await launchUrl(webUri, mode: LaunchMode.platformDefault);
    } catch (e) {
      debugPrint('MapsService.openMapAt: could not open maps ($lat,$lng): $e');
    }
  }
}
