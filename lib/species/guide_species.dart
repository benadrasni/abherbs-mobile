import 'package:abherbs_flutter/data/guide_results.dart';
import 'package:abherbs_flutter/data/plant_translation.dart';
import 'package:abherbs_flutter/data/utils.dart';
import 'package:abherbs_flutter/seen/observation.dart';
import 'package:intl/intl.dart';

const guideSpeciesRankLimit = 7;

const guideSpeciesSectionIds = [
  'flower',
  'inflorescence',
  'fruit',
  'leaf',
  'stem',
  'habitat',
  'toxicity',
  'herbalism',
  'trivia',
];

class GuideTextRun {
  final String text;
  final bool bold;

  const GuideTextRun(this.text, this.bold);
}

class GuideSpeciesSection {
  final String id;
  final String text;

  const GuideSpeciesSection({required this.id, required this.text});
}

class GuideSpeciesRank {
  final String rank;
  final String latin;
  final String? vernacular;

  const GuideSpeciesRank({
    required this.rank,
    required this.latin,
    this.vernacular,
  });
}

class GuideSighting {
  final String id;
  final String photoPath;
  final DateTime? when;

  /// Lowercase ISO country code, when the row has one.
  final String? country;

  const GuideSighting({
    required this.id,
    required this.photoPath,
    required this.when,
    this.country,
  });
}

class GuideSpeciesSeen {
  final int count;
  final DateTime? last;
  final String? photoPath;

  const GuideSpeciesSeen({
    required this.count,
    required this.last,
    required this.photoPath,
  });
}

class GuideSourceLink {
  final String label;
  final String url;

  const GuideSourceLink({required this.label, required this.url});
}

class GuideVideo {
  final String id;
  final String url;

  const GuideVideo({required this.id, required this.url});
}

class GuideSeenPhoto {
  final String relativePath;
  final DateTime when;
  final double latitude;
  final double longitude;
  final bool fromPhoto;

  const GuideSeenPhoto({
    required this.relativePath,
    required this.when,
    required this.latitude,
    required this.longitude,
    required this.fromPhoto,
  });
}

class GuideSeenDraft {
  final String plant;
  final DateTime when;
  final double latitude;
  final double longitude;
  final String? photoPath;
  final bool fromPhoto;

  const GuideSeenDraft({
    required this.plant,
    required this.when,
    this.latitude = 0,
    this.longitude = 0,
    this.photoPath,
    this.fromPhoto = false,
  });
}

/// The seventeen inflorescence diagrams, in legend order.
const guideInflorescenceKeys = [
  'raceme',
  'spike',
  'spadix',
  'corymb',
  'umbel',
  'compound_umbel',
  'capitulum',
  'head',
  'panicle',
  'compound_spike',
  'cyme',
  'helicoid',
  'rhipidium',
  'scorpioid',
  'scorpioid_thyrse',
  'dichasial_thyrse',
  'double_scorpioid_thyrse',
];

/// Known diagram keys from `plants_v2.inflorescenceType`, primary first.
/// An empty list is a solitary flower: nothing on the legend is marked.
List<String> guideInflorescenceTypes(dynamic raw) {
  final values = <String>[];
  if (raw is List) {
    for (final item in raw) {
      final key = item?.toString() ?? '';
      if (key.isNotEmpty) values.add(key);
    }
  } else if (raw is Map) {
    final keys = raw.keys.map((key) => key.toString()).toList()
      ..sort((a, b) {
        return (int.tryParse(a) ?? 0).compareTo(int.tryParse(b) ?? 0);
      });
    for (final key in keys) {
      final value = raw[key]?.toString() ?? '';
      if (value.isNotEmpty) values.add(value);
    }
  }
  final known = guideInflorescenceKeys.toSet();
  final seen = <String>{};
  return [
    for (final key in values)
      if (known.contains(key) && seen.add(key)) key,
  ];
}

const _fernOrders = {
  'Equisetales', 'Psilotales', 'Ophioglossales', 'Marattiales', 'Osmundales',
  'Hymenophyllales', 'Gleicheniales', 'Schizaeales', 'Salviniales',
  'Cyatheales', 'Polypodiales',
  'Lycopodiales', 'Selaginellales', 'Isoetales',
};

const _fernClades = {
  'Polypodiophyta', 'Polypodiopsida',
  'Lycopodiophyta', 'Lycopodiopsida',
};

const _fernFamilies = {
  'Equisetaceae', 'Psilotaceae', 'Ophioglossaceae', 'Marattiaceae', 'Osmundaceae',
  'Hymenophyllaceae', 'Gleicheniaceae', 'Dipteridaceae', 'Matoniaceae',
  'Schizaeaceae', 'Anemiaceae', 'Lygodiaceae', 'Marsileaceae', 'Salviniaceae',
  'Azollaceae', 'Thyrsopteridaceae', 'Loxsomataceae', 'Culcitaceae',
  'Plagiogyriaceae', 'Cibotiaceae', 'Metaxyaceae', 'Dicksoniaceae', 'Cyatheaceae',
  'Saccolomataceae', 'Cystodiaceae', 'Lonchitidaceae', 'Lindsaeaceae', 'Pteridaceae',
  'Dennstaedtiaceae', 'Cystopteridaceae', 'Rhachidosoraceae', 'Diplaziopsidaceae',
  'Desmophlebiaceae', 'Hemidictyaceae', 'Aspleniaceae', 'Thelypteridaceae',
  'Woodsiaceae', 'Onocleaceae', 'Blechnaceae', 'Athyriaceae', 'Didymochlaenaceae',
  'Hypodematiaceae', 'Dryopteridaceae', 'Nephrolepidaceae', 'Lomariopsidaceae',
  'Tectariaceae', 'Oleandraceae', 'Davalliaceae', 'Polypodiaceae',
  'Lycopodiaceae', 'Huperziaceae', 'Selaginellaceae', 'Isoetaceae',
};

/// True when the stored path names a fern or lycophyte order, clade, or family.
/// Same rule as ingest `constants.is_fern`.
bool guideIsFern(dynamic apg) {
  if (apg is! Map) return false;
  for (final value in apg.values) {
    final name = value?.toString() ?? '';
    if (_fernOrders.contains(name) ||
        _fernClades.contains(name) ||
        _fernFamilies.contains(name)) {
      return true;
    }
  }
  return false;
}

class GuideSpecies {
  final String name;
  final String? author;
  final String? label;
  final List<String> names;
  final String? description;
  final List<GuideSpeciesSection> sections;
  final List<String> inflorescenceTypes;
  final int heightFrom;
  final int heightTo;
  final int floweringFrom;
  final int floweringTo;
  final int toxicityClass;
  final String? orderLatin;
  final String? orderLabel;
  final String? familyLatin;
  final String? familyLabel;
  final List<GuideSpeciesRank> ranks;
  final List<String> photoPaths;
  final String? platePath;
  final List<GuideVideo> videos;
  final String? mapPath;
  final List<GuideSourceLink> sources;
  final List<GuideSighting> sightings;
  final GuideSpeciesSeen? seen;

  /// Catalog id. Favorites are stored under this key. Missing on a plant
  /// that is not in the book.
  final String? id;

  /// Polypodiopsida or Lycopodiopsida. The flower, inflorescence, and fruit
  /// headings then read as sori, the fertile frond, and the spores.
  final bool fern;

  const GuideSpecies({
    required this.name,
    required this.author,
    required this.label,
    required this.names,
    required this.description,
    required this.sections,
    required this.inflorescenceTypes,
    required this.heightFrom,
    required this.heightTo,
    required this.floweringFrom,
    required this.floweringTo,
    this.toxicityClass = 0,
    required this.orderLatin,
    required this.orderLabel,
    required this.familyLatin,
    required this.familyLabel,
    required this.ranks,
    required this.photoPaths,
    required this.platePath,
    this.videos = const [],
    required this.mapPath,
    required this.sources,
    required this.sightings,
    required this.seen,
    this.id,
    this.fern = false,
  });

  bool get hasVernacular => distinctVernacular(label, name) != null;

  GuideSpeciesSection? sectionById(String id) {
    for (final section in sections) {
      if (section.id == id) return section;
    }
    return null;
  }
}

GuideSpecies? assembleGuideSpecies({
  required String name,
  required Map plant,
  required PlantTranslation translation,
  required Map<String, String> vernaculars,
  required List<GuideSighting> sightings,
  GuideSpeciesSeen? seen,
}) {
  final latin = _text(plant['name']) ?? name;
  if (latin.isEmpty) return null;
  final family = guideFamilyLatin(plant['APGIV']);
  final order = guideOrderLatin(plant['APGIV']);
  return GuideSpecies(
    name: latin,
    author: _text(plant['author']),
    label: _text(translation.label),
    names: guideAlsoNames(translation, latin),
    description: guideBodyText(translation.description),
    sections: guideSpeciesSections(translation),
    inflorescenceTypes: guideInflorescenceTypes(plant['inflorescenceType']),
    heightFrom: _int(plant['heightFrom']),
    heightTo: _int(plant['heightTo']),
    floweringFrom: _int(plant['floweringFrom']),
    floweringTo: _int(plant['floweringTo']),
    toxicityClass: guideToxicityClass(plant['toxicityClass']),
    orderLatin: order,
    orderLabel: order == null ? null : vernaculars[order],
    familyLatin: family,
    familyLabel: family == null ? null : vernaculars[family],
    ranks: guideSpeciesRanks(plant['APGIV'], vernaculars),
    photoPaths: guidePhotoPaths(plant['photoUrls']),
    platePath: guideStoragePhoto(plant['illustrationUrl']),
    videos: guideYoutubeVideos(plant['videoUrls']),
    mapPath: guideDistributionPath(_text(plant['illustrationUrl'])),
    sources: guideSourceLinks(_sourceUrls(translation, plant)),
    sightings: sightings,
    seen: seen,
    id: _plantId(plant['id']),
    fern: guideIsFern(plant['APGIV']),
  );
}

List<GuideSpeciesSection> guideSpeciesSections(PlantTranslation translation) {
  final values = {
    'flower': translation.flower,
    'inflorescence': translation.inflorescence,
    'fruit': translation.fruit,
    'leaf': translation.leaf,
    'stem': translation.stem,
    'habitat': translation.habitat,
    'toxicity': translation.toxicity,
    'herbalism': translation.herbalism,
    'trivia': translation.trivia,
  };
  return [
    for (final id in guideSpeciesSectionIds)
      if (guideBodyText(values[id]) != null)
        GuideSpeciesSection(id: id, text: guideBodyText(values[id])!),
  ];
}

int guideToxicityClass(dynamic raw) {
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return 0;
}

/// Facts-row label. Class 1 is poisonous, class 2 is slightly poisonous.
String guideToxicityClassLabel({
  required int toxicityClass,
  required String poisonous,
  required String slight,
  required String none,
}) {
  if (toxicityClass == 1) return poisonous;
  if (toxicityClass == 2) return slight;
  return none;
}

String? guideBodyText(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  final plain = trimmed.toLowerCase();
  if (plain == 'none' || plain == 'none.') return null;
  return trimmed;
}

List<String> guideAlsoNames(PlantTranslation translation, String latin) {
  final skip = {
    latin.trim().toLowerCase(),
    if (translation.label != null) translation.label!.trim().toLowerCase(),
  };
  final seen = <String>{};
  final names = <String>[];
  for (final raw in translation.names) {
    final name = raw.toString().trim();
    if (name.isEmpty) continue;
    final key = name.toLowerCase();
    if (skip.contains(key) || !seen.add(key)) continue;
    names.add(name);
  }
  return names;
}

List<GuideSpeciesRank> guideSpeciesRanks(
  dynamic apg,
  Map<String, String> vernaculars,
) {
  if (apg is! Map) return const [];
  final keys = apg.keys.map((key) => key.toString()).where((key) {
    return !key.toLowerCase().contains('regnum');
  }).toList()
    ..sort();
  final ranks = <GuideSpeciesRank>[];
  for (final key in keys) {
    final latin = _text(apg[key]);
    if (latin == null) continue;
    final rank = key.contains('_') ? key.substring(key.indexOf('_') + 1) : key;
    if (rank.isEmpty) continue;
    ranks.add(GuideSpeciesRank(
      rank: rank,
      latin: latin,
      vernacular: vernaculars[latin],
    ));
    if (ranks.length == guideSpeciesRankLimit) break;
  }
  return ranks;
}

/// A `plants_v2` row. Id 0 is a real catalog plant.
bool guidePlantRecord(dynamic raw) {
  return raw is Map && raw['id'] != null;
}

String? guideFamilyLatin(dynamic apg) {
  return _rankLatin(apg, 'Familia');
}

String? guideOrderLatin(dynamic apg) {
  return _rankLatin(apg, 'Ordo');
}

/// Order, then family. A vernacular wins; otherwise the Latin name.
/// A vernacular is shown as stored.
String guideOrderFamilyLine({
  String? orderLabel,
  String? orderLatin,
  String? familyLabel,
  String? familyLatin,
}) {
  String? shown(String? label, String? latin) {
    final preferred = label?.trim();
    final raw =
        (preferred != null && preferred.isNotEmpty) ? preferred : latin?.trim();
    if (raw == null || raw.isEmpty) return null;
    return raw;
  }

  return [
    shown(orderLabel, orderLatin),
    shown(familyLabel, familyLatin),
  ].whereType<String>().join(' · ');
}

/// Latins whose vernaculars the species page needs, including an order
/// or family that sits past the seven-rank slice.
Set<String> guideSpeciesTaxonLatins(dynamic apg) {
  final family = guideFamilyLatin(apg);
  final order = guideOrderLatin(apg);
  return {
    if (family != null) family,
    if (order != null) order,
    for (final rank in guideSpeciesRanks(apg, const {})) rank.latin,
  };
}

String? _rankLatin(dynamic apg, String wanted) {
  if (apg is! Map) return null;
  for (final entry in apg.entries) {
    final key = entry.key.toString();
    final rank = key.contains('_') ? key.substring(key.indexOf('_') + 1) : key;
    if (rank == wanted) return _text(entry.value);
  }
  return null;
}

String? guideTaxonVernacular(dynamic raw, String latin) {
  final names = <String>[];
  if (raw is String) {
    names.add(raw.trim());
  } else if (raw is List) {
    for (final item in raw) {
      if (item is String && item.trim().isNotEmpty) names.add(item.trim());
    }
  } else if (raw is Map) {
    final keys = raw.keys.map((key) => key.toString()).toList()..sort();
    for (final key in keys) {
      final item = raw[key];
      if (item is String && item.trim().isNotEmpty) names.add(item.trim());
    }
  }
  // A lowercase vernacular is still a name when the Latin name is capitalized.
  final exact = latin.trim();
  for (final name in names) {
    if (name.isNotEmpty && name != exact) return name;
  }
  return null;
}

String guideHeightText(
  int from,
  int to, {
  String Function(String low, String high)? centimeters,
  String Function(String low, String high)? meters,
}) {
  if (from <= 0 && to <= 0) return '';
  final lo = from <= to ? from : to;
  final hi = from <= to ? to : from;
  final low = lo < 0 ? 0 : lo;
  final high = hi < 0 ? 0 : hi;
  final cm = centimeters ?? _heightCentimeters;
  final m = meters ?? _heightMeters;
  if (high >= 100) return m(_meters(low), _meters(high));
  return cm('$low', '$high');
}

String _heightCentimeters(String low, String high) => '$low–$high cm';

String _heightMeters(String low, String high) => '$low–$high m';

/// Standalone month name. Lithuanian keeps the genitive, so the label
/// "Žydi vasario–rugsėjo mėn." stays grammatical.
String guideMonthName(String locale, int month) {
  final symbols = DateFormat.yMd(locale).dateSymbols;
  final names = _lithuanian(locale) ? symbols.MONTHS : symbols.STANDALONEMONTHS;
  return names[month - 1];
}

/// Narrow month letter for the year strip. Standalone, so Polish and
/// Ukrainian use the capital form.
String guideNarrowMonth(String locale, int month) {
  return DateFormat.yMd(locale).dateSymbols.STANDALONENARROWMONTHS[month - 1];
}

bool _lithuanian(String locale) {
  final tag = locale.replaceAll('-', '_').toLowerCase();
  return tag == 'lt' || tag.startsWith('lt_');
}

String guideFloweringRange(
  int from,
  int to,
  String Function(int month) monthName,
) {
  if (from < 1 || from > 12 || to < 1 || to > 12) return '';
  final start = monthName(from);
  final end = monthName(to);
  if (start.isEmpty) return '';
  if (from == to || start == end) return start;
  return '$start–$end';
}

List<GuideSighting> guideSightings(dynamic raw) {
  final rows = <MapEntry<String, Map>>[];
  if (raw is List) {
    for (var i = 0; i < raw.length; i++) {
      final row = raw[i];
      if (row is Map) rows.add(MapEntry(i.toString(), row));
    }
  } else if (raw is Map) {
    raw.forEach((key, value) {
      if (value is Map) rows.add(MapEntry(key.toString(), value));
    });
  }
  final sightings = <GuideSighting>[];
  for (final entry in rows) {
    final row = entry.value;
    final status = row['status'];
    if (status != null && status != 'public') continue;
    if (status == null) continue;
    final photo = guideStoragePhoto(_firstPhoto(row));
    if (photo == null) continue;
    final id = _text(row['id']) ?? entry.key;
    sightings.add(GuideSighting(
      id: id,
      photoPath: photo,
      when: guideObservationWhen(row),
      country: guideRowCountry(row[observationCountry]),
    ));
  }
  sightings.sort((a, b) {
    final aw = a.when?.millisecondsSinceEpoch ?? 0;
    final bw = b.when?.millisecondsSinceEpoch ?? 0;
    return bw.compareTo(aw);
  });
  return sightings;
}

GuideSpeciesSeen? guideSpeciesSeen(Iterable<dynamic> rows) {
  var count = 0;
  DateTime? last;
  String? photo;
  String? fallbackPhoto;
  for (final row in rows) {
    if (row is! Map) continue;
    count++;
    final path = guideStoragePhoto(_firstPhoto(row));
    fallbackPhoto ??= path;
    final when = guideObservationWhen(row);
    if (when == null) continue;
    if (last == null || when.isAfter(last)) {
      last = when;
      if (path != null) photo = path;
    }
  }
  if (count == 0) return null;
  return GuideSpeciesSeen(
    count: count,
    last: last,
    photoPath: photo ?? fallbackPhoto,
  );
}

GuideSpeciesSeen guideSeenAfterAdd(
  GuideSpeciesSeen? current,
  GuideSeenDraft draft,
) {
  final count = (current?.count ?? 0) + 1;
  final currentLast = current?.last;
  final draftWins = currentLast == null || !draft.when.isBefore(currentLast);
  if (draftWins) {
    return GuideSpeciesSeen(
      count: count,
      last: draft.when,
      photoPath: draft.photoPath ?? current?.photoPath,
    );
  }
  return GuideSpeciesSeen(
    count: count,
    last: currentLast,
    photoPath: current?.photoPath,
  );
}

DateTime? guideObservationWhen(Map row) {
  final date = row['date'];
  final raw = date is Map ? date['time'] : row['time'];
  if (raw is! num || raw <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(raw.toInt());
}

String? guideDistributionPath(String? illustrationUrl) {
  if (illustrationUrl == null || illustrationUrl.isEmpty) return null;
  final slash = illustrationUrl.lastIndexOf('/');
  final file =
      slash >= 0 ? illustrationUrl.substring(slash + 1) : illustrationUrl;
  final dot = file.lastIndexOf('.');
  if (dot <= 0) return null;
  final prefix = slash >= 0 ? illustrationUrl.substring(0, slash + 1) : '';
  return storagePhotos +
      prefix +
      file.substring(0, dot) +
      '_distribution' +
      file.substring(dot);
}

final _youtubeId = RegExp(r'^[A-Za-z0-9_-]{11}$');

/// YouTube id from a watch, embed, shorts, or youtu.be URL.
String? guideYoutubeId(String raw) {
  final url = raw.trim();
  if (url.isEmpty) return null;
  if (!url.contains('http') && _youtubeId.hasMatch(url)) return url;
  final patterns = [
    RegExp(
      r'^https?:\/\/(?:www\.|m\.)?youtube\.com\/watch\?(?:.*&)?v=([A-Za-z0-9_-]{11})',
    ),
    RegExp(
      r'^https?:\/\/(?:www\.|m\.)?youtube(?:-nocookie)?\.com\/embed\/([A-Za-z0-9_-]{11})',
    ),
    RegExp(r'^https?:\/\/youtu\.be\/([A-Za-z0-9_-]{11})'),
    RegExp(
      r'^https?:\/\/(?:www\.|m\.)?youtube\.com\/shorts\/([A-Za-z0-9_-]{11})',
    ),
    RegExp(
      r'^https?:\/\/(?:music\.)?youtube\.com\/watch\?(?:.*&)?v=([A-Za-z0-9_-]{11})',
    ),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    final id = match?.group(1);
    if (id != null) return id;
  }
  return null;
}

/// `plants_v2.videoUrls`, as a list or a numeric map. Duplicate ids are dropped.
List<GuideVideo> guideYoutubeVideos(dynamic raw) {
  final values = <dynamic>[];
  if (raw is List) {
    values.addAll(raw);
  } else if (raw is Map) {
    final keys = raw.keys.map((key) => key.toString()).toList()..sort();
    for (final key in keys) {
      values.add(raw[key]);
    }
  } else if (raw is String) {
    values.add(raw);
  }
  final seen = <String>{};
  final videos = <GuideVideo>[];
  for (final value in values) {
    if (value is! String) continue;
    final id = guideYoutubeId(value);
    if (id == null || !seen.add(id)) continue;
    videos.add(GuideVideo(id: id, url: value.trim()));
  }
  return videos;
}

List<String> guidePhotoPaths(dynamic raw) {
  final paths = <String>[];
  void add(dynamic value) {
    final path = guideStoragePhoto(value);
    if (path != null) paths.add(path);
  }

  if (raw is List) {
    for (final item in raw) {
      add(item);
    }
  } else if (raw is Map) {
    final keys = raw.keys.map((key) => key.toString()).toList()..sort();
    for (final key in keys) {
      add(raw[key]);
    }
  }
  return paths;
}

String? guideStoragePhoto(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  if (trimmed.startsWith('http://') ||
      trimmed.startsWith('https://') ||
      trimmed.startsWith(storagePhotos) ||
      trimmed.startsWith(storageObservations)) {
    return trimmed;
  }
  return storagePhotos + trimmed;
}

List<GuideSourceLink> guideSourceLinks(Iterable<String> urls) {
  final seen = <String>{};
  final links = <GuideSourceLink>[];
  for (final url in urls) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) continue;
    var host = uri.host.toLowerCase();
    if (host.startsWith('www.')) host = host.substring(4);
    if (!seen.add(host)) continue;
    links.add(GuideSourceLink(label: host, url: url.trim()));
  }
  return links;
}

List<GuideTextRun> guideTextRuns(String text) {
  final runs = <GuideTextRun>[];
  final parts = text.split('<b>');
  for (var i = 0; i < parts.length; i++) {
    final part = parts[i];
    if (part.isEmpty) continue;
    if (i == 0) {
      runs.add(GuideTextRun(part, false));
      continue;
    }
    final close = part.indexOf('</b>');
    if (close < 0) {
      runs.add(GuideTextRun(part, true));
      continue;
    }
    if (close > 0) runs.add(GuideTextRun(part.substring(0, close), true));
    final rest = part.substring(close + 4);
    if (rest.isNotEmpty) runs.add(GuideTextRun(rest, false));
  }
  return runs;
}

String _meters(int centimeters) {
  final meters = centimeters / 100;
  if (meters == meters.roundToDouble()) return meters.toStringAsFixed(0);
  return meters.toStringAsFixed(1);
}

String? _text(dynamic value) {
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  return trimmed;
}

/// Catalog id as stored on the plant, whether the snapshot holds an int or
/// a string. Zero is a real id.
String? _plantId(dynamic value) {
  if (value is int) return '$value';
  if (value is num) {
    final whole = value.toInt();
    if (whole == value) return '$whole';
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    return trimmed;
  }
  return null;
}

int _int(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return 0;
}

String? _firstPhoto(Map row) {
  final raw = row['photoPaths'];
  if (raw is List) {
    for (final item in raw) {
      if (item != null && item.toString().trim().isNotEmpty) {
        return item.toString();
      }
    }
  } else if (raw is Map) {
    final keys = raw.keys.map((key) => key.toString()).toList()..sort();
    for (final key in keys) {
      final item = raw[key];
      if (item != null && item.toString().trim().isNotEmpty) {
        return item.toString();
      }
    }
  }
  return null;
}

List<String> _sourceUrls(PlantTranslation translation, Map plant) {
  final urls = <String>[];
  void add(dynamic raw) {
    if (raw is String && raw.trim().isNotEmpty) urls.add(raw.trim());
    if (raw is List || raw is Map) {
      for (final item in raw is Map ? raw.values : raw as List) {
        add(item);
      }
    }
  }

  add(translation.wikipedia);
  add(plant['wikilinks']);
  add(translation.sourceUrls);
  add(plant['sourceUrls']);
  return urls;
}
