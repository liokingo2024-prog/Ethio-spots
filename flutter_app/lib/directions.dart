import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'directory.dart';

extension MapDestination on Spot {
  MapPoint? get pin => hasPin ? MapPoint(latitude, longitude) : null;
}

extension on MapPoint {
  String get google => '$latitude,$longitude';
  String get osrm =>
      '${longitude.toStringAsFixed(6)},${latitude.toStringAsFixed(6)}';
}

Uri googleDirections(Spot destination, {MapPoint? start, Spot? from}) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      if (start != null)
        'origin': start.google
      else if (from != null)
        'origin': from.pin?.google ?? '${from.name}, ${from.address}',
      'destination':
          destination.pin?.google ??
          '${destination.name}, ${destination.address}',
    });

class DrivingRoute {
  final List<MapPoint> points;
  final double km;
  final int minutes;
  const DrivingRoute(this.points, this.km, this.minutes);

  /// Called only after the user requests a road route. The assistant never
  /// chooses the server or receives the coordinates or route geometry.
  static Future<DrivingRoute?> fetch(MapPoint start, MapPoint end) async {
    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/${start.osrm};${end.osrm}',
      {'overview': 'simplified', 'geometries': 'geojson'},
    );
    final client = http.Client();
    try {
      final response = await client
          .get(uri)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      return parse(jsonDecode(response.body));
    } on Exception {
      return null;
    } finally {
      client.close();
    }
  }

  static DrivingRoute? parse(Object? data) {
    if (data
        case {
          'code': 'Ok',
          'routes': [
            {
              'distance': num meters,
              'duration': num seconds,
              'geometry': {'type': 'LineString', 'coordinates': List coords},
            },
            ...,
          ],
        }
        when meters.isFinite &&
            meters > 0 &&
            seconds.isFinite &&
            seconds >= 0 &&
            coords.length >= 2 &&
            coords.length <= 10000) {
      final points = <MapPoint>[];
      for (final pair in coords) {
        if (pair case [
          num lng,
          num lat,
        ] when lng.abs() <= 180 && lat.abs() <= 85.05112878) {
          points.add(MapPoint(lat.toDouble(), lng.toDouble()));
        } else {
          return null;
        }
      }
      return DrivingRoute(points, meters / 1000, (seconds / 60).ceil());
    }
    return null;
  }
}
