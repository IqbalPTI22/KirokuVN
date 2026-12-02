import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:kirokuvn/ui/game_detail/game_info_format.dart';

VnMetadata _meta({int? minutes, int? votes, int? rating}) => VnMetadata(
  vndbId: 'v1',
  title: 'T',
  syncedAt: DateTime(2026),
  lengthMinutes: minutes,
  lengthVotes: votes,
  lengthRating: rating,
);

void main() {
  test('formats minutes as minutes or hours', () {
    expect(formatMinutes(45), '45 min');
    expect(formatMinutes(60), '1 hour');
    expect(formatMinutes(90), '1.5 hours');
    expect(formatMinutes(1800), '30 hours');
  });

  test('prefers the voted average and shows the vote count', () {
    expect(
      lengthText(_meta(minutes: 1800, votes: 120)),
      '30 hours (120 votes)',
    );
    expect(lengthText(_meta(minutes: 1800, votes: 1)), '30 hours (1 vote)');
  });

  test('falls back to the rough rating, then to nothing', () {
    expect(
      lengthText(_meta(rating: 3)),
      'Medium (10-30 hours), rough estimate',
    );
    expect(lengthText(_meta()), isNull);
  });
}
