import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:waylight_mobile/data/services/api/api_client.dart';
import 'package:waylight_mobile/data/services/api/weather_api.dart';
import 'package:waylight_mobile/domain/models/weather.dart';
import 'package:waylight_mobile/utils/result.dart';

import '../../../testing/fakes/fake_server_repository.dart';

void main() {
  // Recorded from https://demo.getwaylight.app (GET /api/weather).
  final demo = File('test/fixtures/weather_demo.json').readAsStringSync();

  test('reads the weather of the demo', () {
    final weather = parseWeather(jsonDecode(demo))!;

    expect(weather.temperature, 14.2);
    expect(weather.condition, WeatherCondition.partlyCloudy);
    expect(weather.days, isNotEmpty);
    expect(weather.days.first.date, DateTime(2026, 11, 19));
    expect(weather.days.first.max, 16);
  });

  test('reads the day flag and the sun times; old servers read as day', () {
    final weather = parseWeather({
      'temperature': 3,
      'apparentTemperature': 1,
      'weatherCode': 0,
      'isDay': false,
      'days': [
        {
          'date': '2026-11-19',
          'temperatureMin': 1,
          'temperatureMax': 5,
          'weatherCode': 0,
          'sunrise': '2026-11-19T06:30:00Z',
          'sunset': '2026-11-19T15:45:00Z',
        },
        {
          'date': '2026-11-20',
          'temperatureMin': 1,
          'temperatureMax': 5,
          'weatherCode': 0,
          'sunrise': null,
        },
      ],
    })!;
    expect(weather.isDay, isFalse);
    expect(weather.days.first.sunrise, DateTime.utc(2026, 11, 19, 6, 30));
    expect(weather.days.first.sunset, DateTime.utc(2026, 11, 19, 15, 45));
    expect(weather.days.last.sunrise, isNull);

    expect(parseWeather(jsonDecode(demo))!.isDay, isTrue);
  });

  test('rejects other JSON', () {
    expect(parseWeather(null), isNull);
    expect(parseWeather({'temperature': 'warm'}), isNull);
  });

  test('asks the server for the place', () async {
    late Uri asked;
    final api = WeatherApi(
      ApiClient(
        client: MockClient((request) async {
          asked = request.url;
          return http.Response(demo, 200);
        }),
      ),
    );

    final result = await api.weather(testServer(), lat: 52.52, lon: 13.41);

    expect(result, isA<Ok<Weather>>());
    expect(asked.path, '/api/weather');
    expect(asked.queryParameters, {'lat': '52.52', 'lon': '13.41'});
  });

  test('maps WMO codes like the web interface', () {
    expect(WeatherCondition.fromCode(0), WeatherCondition.clearSky);
    expect(WeatherCondition.fromCode(57), WeatherCondition.freezingDrizzle);
    expect(
      WeatherCondition.fromCode(99),
      WeatherCondition.thunderstormWithHail,
    );
    expect(WeatherCondition.fromCode(42), WeatherCondition.unknown);
  });
}
