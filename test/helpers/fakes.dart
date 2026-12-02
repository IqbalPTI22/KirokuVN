import 'package:kirokuvn/core/launcher/game_launcher.dart';
import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/system/external_links.dart';

class FakeGameLauncher implements GameLauncher {
  final launched = <Game>[];
  GameLaunchException? error;

  @override
  Future<void> launch(Game game) async {
    final failure = error;
    if (failure != null) throw failure;
    launched.add(game);
  }
}

class FakeExternalLinks implements ExternalLinks {
  final opened = <Uri>[];
  bool succeeds = true;

  @override
  Future<bool> open(Uri url) async {
    opened.add(url);
    return succeeds;
  }
}
