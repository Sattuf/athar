// Domain entities: plain immutable Dart. No Flutter, no SQL, no JSON here.

enum Layer { ishaq, hisham, poetry, aqwal }

enum ReadingLevel { young, kids, teen, adult }

enum ContentStatus { draft, inReview, approved, rejected }

final class SourceRef {
  const SourceRef({required this.sourceId, required this.vol, required this.page, this.url});
  final String sourceId;
  final int vol;
  final int page;
  final String? url;
}

final class NarrationItem {
  const NarrationItem({
    required this.id, required this.eventId, required this.sectionId, required this.order,
    required this.text, required this.quote, required this.layer, required this.kidsAllowed, required this.refs,
  });
  final String id; // global, e.g. 'hijra.2.3' — stable forever (docs/DATA_MODEL.md §ID policy)
  final String eventId;
  final String sectionId;
  final int order;
  final String text; // our wording
  final String quote; // verbatim from the source
  final Layer layer;
  final bool kidsAllowed;
  final List<SourceRef> refs;
}

final class Section {
  const Section({required this.id, required this.title, required this.order});
  final String id;
  final String title;
  final int order;
}

final class SiraEvent {
  const SiraEvent({required this.id, required this.title, required this.summary, required this.summaryRefs,
      this.dateHijri, this.dateGregorian, required this.sections, this.sortKey = 0});
  final String id;
  /// Place in the Sira, ascending: events are listed in this order (content `event.sort_key`).
  final int sortKey;
  final String title;
  final String summary;
  final List<SourceRef> summaryRefs;
  final String? dateHijri;
  final String? dateGregorian;
  final List<Section> sections;
}

final class Person {
  const Person({required this.id, required this.name, this.honorific, this.lineage});
  final String id;
  final String name;
  final String? honorific; // shown after the name on first mention per screen
  final Lineage? lineage; // null in packs built before person_lineage existed
}

/// A person's lineage (nasab) — or, when the book gives none, how it identifies them — quoted verbatim from its page.
final class Lineage {
  const Lineage({required this.isNasab, required this.quote, required this.layer, required this.ref, this.note});
  final bool isNasab;
  final String quote;
  final Layer layer;
  final SourceRef ref;
  final String? note; // our wording (e.g. taken from a son's lineage)
}

final class Place {
  const Place({required this.id, required this.name, this.lat, this.lng, required this.coordsApproximate});
  final String id;
  final String name;
  final double? lat;
  final double? lng;
  final bool coordsApproximate;
}

final class RouteStation {
  const RouteStation({required this.order, required this.names, this.lat, this.lng});
  final int order;
  final List<String> names; // first = primary; others = variants (فيه أقوال)
  final double? lat;
  final double? lng;
}

final class Scene {
  const Scene({required this.id, required this.order, required this.title, required this.texts, this.imageAsset, this.audioAsset, this.art});
  final String id;
  final int order;
  final String title;
  final Map<ReadingLevel, String> texts; // young / kids / teen
  final String? imageAsset;
  final String? audioAsset;
  /// Which drawn place to paint until real art exists (schema v2); null in v1 packs.
  final String? art;
}

final class SearchHit {
  const SearchHit({required this.kind, required this.targetId, this.parentId});
  final String kind; // item | person | place | verse
  final String targetId; // global id of the matched unit; for a verse: 'poem.<id>.<n>'
  final String? parentId; // the screen to open when it is not targetId itself (verse → its poem id)
}

/// One verse (بيت): two hemistichs. [aqwal] = the book reports more than one view on it.
final class Verse {
  const Verse({required this.id, required this.order, required this.sadr, required this.ajuz, required this.aqwal, this.sharh});
  final String id; // global, 'poem.<id>.<n>'
  final int order; // 1-based
  final String sadr;
  final String ajuz;
  final bool aqwal;
  final String? sharh; // only after review (CNT-01)
}

final class Poem {
  const Poem({required this.id, required this.eventId, required this.title, required this.audience, required this.verses, required this.refs, this.note});
  final String id;
  final String eventId;
  final String title;
  final String audience; // 'adult' | 'all'
  final String? note; // Ibn Hishām's note
  final List<Verse> verses;
  final List<SourceRef> refs;
}

/// A book edition we cite (A-Source sheet: book, edition, editors).
final class SourceInfo {
  const SourceInfo({required this.id, required this.title, this.edition, this.editors});
  final String id;
  final String title;
  final String? edition;
  final String? editors;
}

/// A lesson drawn from an event's narrations — our wording, never the book's. [audience] 'adult' = «الدروس المستفادة»;
/// 'kids' = the story's moral. [itemIds] are the narrations it is drawn from (each shown with its source).
final class Lesson {
  const Lesson({required this.id, required this.audience, required this.order, required this.text, required this.itemIds});
  final String id;
  final String audience;
  final int order;
  final String text;
  final List<String> itemIds;
}

/// One question of a kids' story quiz. [answer] indexes [choices].
final class QuizQuestion {
  const QuizQuestion({required this.id, required this.order, required this.question, required this.choices, required this.answer, required this.itemIds});
  final String id;
  final int order;
  final String question;
  final List<String> choices;
  final int answer;
  final List<String> itemIds;
}

/// A reviewed YouTube video. Played only in YouTube's embedded player ([embedUrl]); never downloaded (AGENTS.md §5).
final class Video {
  const Video({required this.id, required this.youtubeId, required this.title, required this.channel, required this.audience,
      this.thumbnailUrl, this.durationS, this.views});
  final String id;
  final String youtubeId;
  final String title;
  final String channel;
  final String audience; // 'adult' | 'kids'
  final String? thumbnailUrl;
  final int? durationS;
  final int? views;
  Uri get embedUrl => Uri.parse('https://www.youtube-nocookie.com/embed/$youtubeId');
}

/// Further reading outside the book (an article, the book's page online, a map or timeline). Adults only.
final class ExternalLink {
  const ExternalLink({required this.id, required this.kind, required this.title, required this.publisher, required this.url, this.summary, this.licence});
  final String id;
  final String kind; // article | map | timeline | book
  final String title;
  final String publisher;
  final Uri url;
  final String? summary;
  final String? licence;
}
