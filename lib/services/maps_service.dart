import 'package:url_launcher/url_launcher.dart';

class MapsService {
  /// Opens Google Maps navigation to a specific query (like 'nearby hospital')
  Future<void> navigateTo(String query) async {
    final Uri url = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not launch Google Maps for query: $query');
    }
  }

  /// Opens Google Maps with coordinates
  Future<void> openMapAt(double lat, double lng) async {
    final Uri url = Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not launch Google Maps');
    }
  }
}
