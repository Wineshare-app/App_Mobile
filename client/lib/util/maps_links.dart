import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;

bool get _apple => defaultTargetPlatform == TargetPlatform.iOS;

/// Itinéraire vers [destination] (« lat,lng » ou adresse) : Plans sur iOS, Google Maps ailleurs.
Uri directionsUri(String destination) => Uri.parse(_apple
    ? 'https://maps.apple.com/?daddr=${Uri.encodeComponent(destination)}'
    : 'https://www.google.com/maps/dir/?api=1&destination=${Uri.encodeComponent(destination)}');

/// Recherche du lieu [query] : Plans sur iOS, Google Maps ailleurs.
Uri placeSearchUri(String query) => Uri.parse(_apple
    ? 'https://maps.apple.com/?q=${Uri.encodeComponent(query)}'
    : 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}');
