import 'package:latlong2/latlong.dart';


/// A place the driver picked in the search bar.
class Place {
  final String address;
  final String title;
  final double lat;
  final double lng;

  const Place({required this.address, required this.title, required this.lat, required this.lng});

  LatLng get latLng => LatLng(lat, lng);
}

class PlaceSuggestion {
  final String placeId;
  final String title;
  final String subtitle;
  const PlaceSuggestion({required this.placeId, required this.title, required this.subtitle});
}
