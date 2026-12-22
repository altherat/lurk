import 'package:lurk/core/platforms.dart';
import 'package:lurk/models/community.dart';

enum Flavor {
  
  combined(
    platforms: [Platform.reddit, Platform.lemmy],
    // Digg is turned off for now. To bring it back, move it to `platforms` and add `diggFrontPage` to `defaultCommunities`.
    disabledPlatforms: [Platform.digg],
    defaultCommunities: [
      redditPopular,
      redditAll,
      lemmyFrontPage
    ]
  ),

  reddit(
    platforms: [Platform.reddit],
    defaultCommunities: [
      redditPopular,
      redditAll,
    ]
  ),

  digg(
    platforms: [Platform.digg],
    defaultCommunities: [
      diggFrontPage
    ]
  ),

  lemmy(
    platforms: [Platform.lemmy],
    defaultCommunities: [
      lemmyFrontPage
    ]
  );

  final List<Platform> platforms;
  final List<Community> defaultCommunities;
  final List<Platform> disabledPlatforms;

  const Flavor({
    required this.platforms,
    required this.defaultCommunities,
    this.disabledPlatforms = const []
  });

}

class F {
  
  static late final Flavor appFlavor;

  static String get name => appFlavor.name;

}

const Community redditPopular = Community(
  platform: Platform.reddit,
  name: 'popular',
  host: 'www.reddit.com',
);

const Community redditAll = Community(
  platform: Platform.reddit,
  name: 'all',
  host: 'www.reddit.com',
);

const Community diggFrontPage = Community(
  platform: Platform.digg,
  name: null,
  host: 'digg.com',
);

const Community lemmyFrontPage = Community(
  platform: Platform.lemmy,
  name: null,
  host: 'lemmy.world',
);
