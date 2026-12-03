import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/maps_links.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('iOS : itinéraire et recherche ouvrent Plans, jamais Google', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(directionsUri('48.85,2.35').toString(), 'https://maps.apple.com/?daddr=48.85%2C2.35');
    expect(placeSearchUri('Le Barav, Paris').toString(), 'https://maps.apple.com/?q=Le%20Barav%2C%20Paris');
  });

  test('ailleurs : Google Maps', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(directionsUri('48.85,2.35').host, 'www.google.com');
    expect(placeSearchUri('Paris').host, 'www.google.com');
  });
}
