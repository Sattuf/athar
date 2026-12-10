import 'package:athar_core/athar_core.dart';

import 'entities.dart';

/// The only way features read content. Implementations live in data/. Features never see SQL.
/// Every method returns a [Result]; none throws.
abstract interface class ContentRepository {
  Future<Result<List<SiraEvent>>> events();
  Future<Result<SiraEvent>> event(String eventId);

  /// Below [ReadingLevel.adult], items with kids_allowed = 0 are never returned.
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult});
  Future<Result<NarrationItem>> item(String itemId, {ReadingLevel level = ReadingLevel.adult});

  Future<Result<List<Person>>> people(String eventId);
  Future<Result<Person>> person(String personId);

  /// Items linked to a person through item_people (CNT-03). Empty until those links are authored.
  Future<Result<List<NarrationItem>>> itemsForPerson(String personId, {ReadingLevel level = ReadingLevel.adult});

  Future<Result<List<Place>>> places(String eventId);
  Future<Result<List<RouteStation>>> route(String eventId);
  Future<Result<List<SourceRef>>> routeRefs(String eventId);
  Future<Result<List<Scene>>> scenes(String eventId);
  Future<Result<List<Poem>>> poems(String eventId);
  Future<Result<Poem>> poem(String poemId);
  Future<Result<SourceInfo>> source(String sourceId);

  /// Lessons of an event for one audience ('adult' or 'kids'), in order. Empty for packs without them.
  Future<Result<List<Lesson>>> lessons(String eventId, {String audience = 'adult'});
  /// The kids' story quiz of an event, in order.
  Future<Result<List<QuizQuestion>>> quiz(String eventId);
  /// Reviewed videos of an event for one audience.
  Future<Result<List<Video>>> videos(String eventId, {String audience = 'adult'});
  /// Whether the videos were ever searched for (false: tools/youtube_search.py has not run with a YouTube key).
  Future<Result<bool>> videosFetched(String eventId);
  /// Further reading outside the book.
  Future<Result<List<ExternalLink>>> links(String eventId);

  /// Local search. Below [ReadingLevel.adult], items with kids_allowed = 0 never appear.
  Future<Result<List<SearchHit>>> search(String query, {int limit = 50, ReadingLevel level = ReadingLevel.adult});
}
