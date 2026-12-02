import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/titles/title_guesser.dart';
import 'package:path/path.dart' as p;

void main() {
  final guesser = TitleGuesser(context: p.Context(style: p.Style.windows));

  test('suggests the folder name first, then the exe name', () {
    final guesses = guesser.suggest(
      exePath: r'C:\Games\Steins;Gate\sg.exe',
      folderPath: r'C:\Games\Steins;Gate',
    );

    expect(guesses.map((g) => g.text), ['Steins;Gate', 'sg']);
    expect(guesses.first.source, GuessSource.folder);
    expect(guesses.last.source, GuessSource.executable);
  });

  test('drops the exe name when it matches the folder name', () {
    final guesses = guesser.suggest(
      exePath: r'C:\Games\Ever17\ever17.exe',
      folderPath: r'C:\Games\Ever17',
    );

    expect(guesses.map((g) => g.text), ['Ever17']);
  });

  test('turns underscores into spaces and collapses whitespace', () {
    final guesses = guesser.suggest(
      exePath: r'C:\Games\a\start.exe',
      folderPath: r'C:\Games\Ever17__the_out  of_infinity',
    );

    expect(guesses.first.text, 'Ever17 the out of infinity');
  });
}
