import 'package:flutter_test/flutter_test.dart';
import 'package:waylight_mobile/domain/models/weather.dart';

void main() {
  ForecastDay day(int d, {DateTime? sunrise, DateTime? sunset}) => ForecastDay(
    date: DateTime(2026, 11, d),
    min: 1,
    max: 5,
    condition: WeatherCondition.clearSky,
    precipitationProbability: 0,
    sunrise: sunrise,
    sunset: sunset,
  );

  Weather weather({required bool isDay, required List<ForecastDay> days}) =>
      Weather(
        temperature: 3,
        apparentTemperature: 1,
        condition: WeatherCondition.clearSky,
        days: days,
        isDay: isDay,
      );

  final days = [
    day(
      19,
      sunrise: DateTime.utc(2026, 11, 19, 6, 30),
      sunset: DateTime.utc(2026, 11, 19, 15, 45),
    ),
    day(
      20,
      sunrise: DateTime.utc(2026, 11, 20, 6, 32),
      sunset: DateTime.utc(2026, 11, 20, 15, 43),
    ),
  ];

  test('day and night follow sunrise and sunset, not the fetch (#346)', () {
    // Fetched at night, asked at noon: the sun is up.
    final w = weather(isDay: false, days: days);
    expect(w.isDayAt(DateTime.utc(2026, 11, 19, 12)), isTrue);
    expect(w.isDayAt(DateTime.utc(2026, 11, 19, 16)), isFalse);
    expect(w.isDayAt(DateTime.utc(2026, 11, 20, 6, 31)), isFalse);
    expect(w.isDayAt(DateTime.utc(2026, 11, 20, 7)), isTrue);
  });

  test('before the first sun time it is the opposite of that event', () {
    final w = weather(isDay: true, days: days);
    expect(w.isDayAt(DateTime.utc(2026, 11, 19, 3)), isFalse);
    final onlySunset = weather(
      isDay: false,
      days: [day(19, sunset: DateTime.utc(2026, 11, 19, 15))],
    );
    expect(onlySunset.isDayAt(DateTime.utc(2026, 11, 19, 10)), isTrue);
  });

  test('without sun times, or long after them, the fetch decides', () {
    expect(
      weather(
        isDay: false,
        days: [day(19)],
      ).isDayAt(DateTime.utc(2026, 11, 19)),
      isFalse,
    );
    expect(
      weather(isDay: true, days: [day(19)]).isDayAt(DateTime.utc(2026, 11, 19)),
      isTrue,
    );
    final w = weather(isDay: false, days: days);
    expect(w.isDayAt(DateTime.utc(2026, 12, 5, 12)), isFalse);
  });
}
