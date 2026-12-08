import 'package:athar_core/athar_core.dart';

import 'entities.dart';

/// The only way features read content. Implementations live in data/. Features never see SQL.
abstract interface class ContentRepository {
  Future<Result<List<SiraEvent>>> events();
  Future<Result<SiraEvent>> event(String eventId);
  Future<Result<List<NarrationItem>>> items(String eventId, {ReadingLevel level = ReadingLevel.adult});
  Future<Result<List<Person>>> people(String eventId);
  Future<Result<List<Place>>> places(String eventId);
  Future<Result<List<RouteStation>>> route(String eventId);
  Future<Result<List<Scene>>> scenes(String eventId);
  /// Local search. Below [ReadingLevel.adult], items with kids_allowed = 0 never appear.
  Future<Result<List<SearchHit>>> search(String query, {int limit = 50, ReadingLevel level = ReadingLevel.adult});
}
