import 'package:abherbs_flutter/generated/l10n.dart';
import 'package:abherbs_flutter/data/guide_data.dart';
import 'package:abherbs_flutter/data/guide_results.dart';
import 'package:abherbs_flutter/shell/guide_theme.dart';
import 'package:abherbs_flutter/shell/guide_widgets.dart';
import 'package:abherbs_flutter/shell/guide_analytics.dart';
import 'package:abherbs_flutter/species/species_page.dart';
import 'package:abherbs_flutter/data/utils.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Day heading for New in the book: Today, Yesterday, or the date with the year.
///
/// [date] keeps the calendar day of a date-only `lists_custom/new` key.
String guideNewDayLabel(
  String locale,
  DateTime date, {
  DateTime? now,
  String todayLabel = 'Today',
  String yesterdayLabel = 'Yesterday',
}) {
  final clock = now ?? DateTime.now();
  if (_sameCalendarDay(date, clock)) return todayLabel;
  final yesterday = DateTime(clock.year, clock.month, clock.day - 1);
  if (_sameCalendarDay(date, yesterday)) return yesterdayLabel;
  return DateFormat.yMMMMd(locale).format(
    DateTime(date.year, date.month, date.day),
  );
}

bool _sameCalendarDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

final _datedListPath = RegExp(r'^lists_custom/\d{4}-\d{2}-\d{2}(/list)?$');

/// A new-plants notification opens New in the book, whichever day the payload names.
///
/// Store app 8.3 opens `lists_custom/DATE/list`. The book also keeps
/// `lists_custom/new/DATE`.
bool notificationPathOpensNewInBook(String path) {
  var value = path.trim();
  if (value.startsWith('/')) value = value.substring(1);
  if (value == '$firebaseListsCustom/new' ||
      value.startsWith('$firebaseListsCustom/new/')) {
    return true;
  }
  return _datedListPath.hasMatch(value);
}

/// The Book list a new-plants notification opens.
MaterialPageRoute<dynamic> guideNewInBookRoute() {
  return MaterialPageRoute<dynamic>(
    settings: const RouteSettings(name: guideCustomRouteName, arguments: 'new'),
    builder: (context) {
      final language = contentLanguage(Localizations.localeOf(context));
      return GuideNewPage(
        backLabel: S.of(context).guide_back,
        loadDays: () => loadGuideNewDays(language),
        loadSeen: loadGuideSeenNames,
        onOpenPlant: (context, name) => openGuidePlant(
          context,
          name,
          source: GuidePlantSource.notification,
        ),
      );
    },
  );
}

const _plateGround = Color(0xFFF1E8D6);

/// New in the book: the last 15 to 25 plants, grouped by the day they were added.
class GuideNewPage extends StatefulWidget {
  final String backLabel;
  final List<GuideNewDay>? initialDays;
  final Set<String>? initialSeen;
  final Future<List<GuideNewDay>> Function() loadDays;
  final Future<Set<String>> Function() loadSeen;
  final void Function(BuildContext context, String name) onOpenPlant;

  const GuideNewPage({
    super.key,
    required this.backLabel,
    required this.loadDays,
    required this.loadSeen,
    required this.onOpenPlant,
    this.initialDays,
    this.initialSeen,
  });

  @override
  State<GuideNewPage> createState() => _GuideNewPageState();
}

class _GuideNewPageState extends State<GuideNewPage> {
  List<GuideNewDay>? _days;
  Set<String> _seen = {};
  bool _plates = false;
  bool _loading = false;
  bool _failed = false;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    final days = widget.initialDays;
    if (days != null) {
      _days = days;
      _seen = widget.initialSeen ?? {};
    } else {
      _load();
    }
  }

  int get _count {
    final days = _days;
    if (days == null) return 0;
    var count = 0;
    for (final day in days) {
      count += day.plants.length;
    }
    return count;
  }

  Future<void> _load() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final days = await widget.loadDays();
      final seen = await widget.loadSeen();
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _days = days;
        _seen = seen;
        _loading = false;
      });
    } catch (error) {
      debugPrint('guide new list: $error');
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _loading = false;
        _failed = _days == null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = S.of(context);
    final days = _days;
    final seenCount = days == null
        ? 0
        : guideSeenInList(
            [for (final day in days) ...day.plants],
            _seen,
          );
    return _ListChrome(
      backLabel: widget.backLabel,
      title: strings.guide_new_in_book,
      meta: days == null ? '' : strings.guide_new_added(_count),
      seenCount: days == null ? 0 : seenCount,
      plates: _plates,
      showSwitch: days != null,
      onPhotos: () => setState(() => _plates = false),
      onPlates: () => setState(() => _plates = true),
      body: _body(days),
    );
  }

  List<Widget> _body(List<GuideNewDay>? days) {
    if (days == null && _loading) return const [_Waiting()];
    if (days == null && _failed) return [_Retry(onRetry: _load)];
    if (days == null) return const [];
    final columns = GuideFold.across(
      context,
      GuideWindow.of(context).columns(phone: 2, tablet: 3, wide: 4),
    );
    final rows = <Widget>[];
    final pending = <GuideResultPlant>[];
    void flush() {
      if (pending.isEmpty) return;
      rows.add(_plantRow(columns, [for (final plant in pending) _cell(plant)]));
      pending.clear();
    }

    for (var i = 0; i < days.length; i++) {
      final day = days[i];
      if (day.plants.isEmpty) continue;
      flush();
      rows.add(_DateHeader(day: day, first: rows.isEmpty));
      for (final plant in day.plants) {
        pending.add(plant);
        if (pending.length == columns) flush();
      }
    }
    flush();
    return rows;
  }

  Widget _cell(GuideResultPlant plant) {
    final colors = GuideColors.of(context);
    final vernacular = distinctVernacular(plant.label, plant.name);
    final path = _plates ? plant.platePath : plant.photoPath;
    return InkWell(
      onTap: () => widget.onOpenPlant(context, plant.name),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: _plates ? 2 / 3 : 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GuidePhoto(
                  path: path,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  radius: 10,
                  fit: _plates ? BoxFit.contain : BoxFit.cover,
                  background: _plates ? _plateGround : colors.paper2,
                );
              },
            ),
          ),
          const SizedBox(height: 7),
          Text(
            vernacular ?? plant.name,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: vernacular != null
                ? TextStyle(
                    fontFamily: GuideType.serif,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                    height: 1.15,
                    color: colors.ink,
                  )
                : GuideType.latin(colors).copyWith(fontSize: 16, height: 1.15),
          ),
          if (vernacular != null)
            Text(
              plant.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GuideType.latin(colors).copyWith(
                fontSize: 13,
                height: 1.2,
                color: colors.ink3,
              ),
            ),
          if (_seen.contains(plant.name))
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                S.of(context).guide_seen_mark,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.moss,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A year campaign, newest year first, with the source linked.
class GuideYearPage extends StatefulWidget {
  final String title;
  final String backLabel;
  final String? sourceUrl;
  final List<GuideYearEntry>? initialEntries;
  final Set<String>? initialSeen;
  final DateTime Function() now;
  final Future<GuideYearList> Function() loadList;
  final Future<Set<String>> Function() loadSeen;
  final void Function(BuildContext context, String name) onOpenPlant;
  final void Function(BuildContext context, String path, String genus)?
      onOpenGenus;

  const GuideYearPage({
    super.key,
    required this.title,
    required this.backLabel,
    required this.loadList,
    required this.loadSeen,
    required this.onOpenPlant,
    this.onOpenGenus,
    this.sourceUrl,
    this.initialEntries,
    this.initialSeen,
    this.now = DateTime.now,
  });

  @override
  State<GuideYearPage> createState() => _GuideYearPageState();
}

class _GuideYearPageState extends State<GuideYearPage> {
  List<GuideYearEntry>? _entries;
  String? _sourceUrl;
  Set<String> _seen = {};
  bool _plates = false;
  bool _loading = false;
  bool _failed = false;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    final entries = widget.initialEntries;
    if (entries != null) {
      _entries = entries;
      _sourceUrl = widget.sourceUrl;
      _seen = widget.initialSeen ?? {};
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final ticket = ++_ticket;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final list = await widget.loadList();
      final seen = await widget.loadSeen();
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _entries = list.entries;
        _sourceUrl = list.sourceUrl;
        _seen = seen;
        _loading = false;
      });
    } catch (error) {
      debugPrint('guide year list: $error');
      if (!mounted || ticket != _ticket) return;
      setState(() {
        _loading = false;
        _failed = _entries == null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = S.of(context);
    final entries = _entries;
    final seenCount = entries == null
        ? 0
        : guideSeenInList(
            [
              for (final entry in entries)
                if (entry.plant != null) entry.plant!,
            ],
            _seen,
          );
    final marked =
        entries != null && entries.any((entry) => entry.mark != null);
    // Year campaigns and state lists use the same plant grid as the other
    // lists. The year or the state sits on the card.
    final grid = entries != null;
    return _ListChrome(
      backLabel: widget.backLabel,
      title: widget.title,
      meta: entries == null
          ? ''
          : marked
              ? strings.guide_plants(entries.length)
              : strings.guide_years_newest(entries.length),
      sourceUrl: _sourceUrl,
      seenCount: seenCount,
      plates: _plates,
      showSwitch: entries != null,
      onPhotos: () => setState(() => _plates = false),
      onPlates: () => setState(() => _plates = true),
      padded: grid,
      body: grid ? _grid(entries) : _status(),
    );
  }

  List<Widget> _grid(List<GuideYearEntry> entries) {
    final columns = GuideFold.across(
      context,
      GuideWindow.of(context).columns(phone: 2, tablet: 3, wide: 4),
    );
    final year = widget.now().year;
    final rows = <Widget>[];
    for (var i = 0; i < entries.length; i += columns) {
      final end = i + columns > entries.length ? entries.length : i + columns;
      final slice = entries.sublist(i, end);
      rows.add(
        _plantRow(columns, [
          for (final entry in slice)
            _StateCell(
              entry: entry,
              plates: _plates,
              seen: entry.plant != null && _seen.contains(entry.plant!.name),
              thisYear: entry.mark == null && entry.year == year,
              onTap: _openEntry(context, entry),
            ),
        ]),
      );
    }
    return rows;
  }

  List<Widget> _status() {
    if (_loading) return const [_Waiting()];
    if (_failed) return [_Retry(onRetry: _load)];
    return const [];
  }

  VoidCallback? _openEntry(BuildContext context, GuideYearEntry entry) {
    final plant = entry.plant;
    if (plant != null) {
      return () => widget.onOpenPlant(context, plant.name);
    }
    final path = entry.genusPath;
    final open = widget.onOpenGenus;
    if (path == null || path.isEmpty || open == null) return null;
    return () => open(context, path, entry.genus ?? '');
  }
}

class _ListChrome extends StatelessWidget {
  final String backLabel;
  final String title;
  final String meta;
  final String? sourceUrl;
  final int seenCount;
  final bool plates;
  final bool showSwitch;
  final VoidCallback onPhotos;
  final VoidCallback onPlates;
  final bool padded;
  final List<Widget> body;

  const _ListChrome({
    required this.backLabel,
    required this.title,
    required this.meta,
    required this.seenCount,
    required this.plates,
    required this.showSwitch,
    required this.onPhotos,
    required this.onPlates,
    required this.body,
    this.sourceUrl,
    this.padded = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    final strings = S.of(context);
    final host = sourceUrl == null || sourceUrl!.isEmpty
        ? null
        : guideSourceHost(sourceUrl!);
    return GuideKeyScaffold(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GuideBackButton(label: backLabel),
                GuideFoldLeading(
                  child: (context) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.custom_lists.toUpperCase(),
                          style: GuideType.eyebrow(colors),
                        ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: GuideType.serif,
                          fontWeight: FontWeight.w500,
                          fontSize: 30,
                          height: 1.05,
                          letterSpacing: -0.4,
                          color: colors.ink,
                        ),
                      ),
                      if (meta.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              color: colors.ink3,
                            ),
                            children: [
                              TextSpan(text: meta),
                              if (host != null) ...[
                                const TextSpan(text: ' · '),
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.baseline,
                                  baseline: TextBaseline.alphabetic,
                                  child: GestureDetector(
                                    onTap: () => launchURL(sourceUrl!),
                                    child: Text(
                                      '$host ↗',
                                      style: TextStyle(
                                        fontSize: 14,
                                        height: 1.3,
                                        fontWeight: FontWeight.w600,
                                        color: colors.moss,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (seenCount > 0)
                                TextSpan(
                                  text:
                                      ' · ${strings.guide_you_have_seen(seenCount)}',
                                ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                ),
              ],
            ),
          ),
          if (showSwitch)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: GuideViewSwitch(
                    photos: strings.guide_photos,
                    plates: strings.guide_plates,
                    platesOn: plates,
                    onPhotos: onPhotos,
                    onPlates: onPlates,
                  ),
                ),
              ),
            ),
          SliverPadding(
            padding:
                EdgeInsets.fromLTRB(padded ? 20 : 0, 8, padded ? 20 : 0, 8),
            sliver: SliverList(
              delegate: SliverChildListDelegate(body),
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 16)),
        ],
      ),
    );
  }
}

Widget _plantRow(int columns, List<Widget> cells) {
  // The sliver already insets the row by 20, so the crease is measured
  // from there.
  return GuideFoldRow(
    columns: columns,
    originX: 20,
    padding: const EdgeInsets.only(bottom: 14),
    children: cells,
  );
}

class _StateCell extends StatelessWidget {
  final GuideYearEntry entry;
  final bool plates;
  final bool seen;
  final bool thisYear;
  final VoidCallback? onTap;

  const _StateCell({
    required this.entry,
    required this.plates,
    required this.seen,
    required this.thisYear,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    final strings = S.of(context);
    final plant = entry.plant;
    final genus = entry.genus;
    if (plant == null && genus == null) return const SizedBox.shrink();
    final vernacular =
        plant == null ? null : distinctVernacular(plant.label, plant.name);
    final String? path;
    final bool plate;
    if (genus != null) {
      path = plates
          ? (entry.genusPlatePath ?? entry.genusPhotoPath)
          : (entry.genusPhotoPath ?? entry.genusPlatePath);
      plate = plates || entry.genusPhotoPath == null;
    } else {
      path = plates ? plant!.platePath : plant!.photoPath;
      plate = plates;
    }
    final genusSpoken = genus == null ? null : entry.genusVernacular;
    final title = genusSpoken ?? genus ?? vernacular ?? plant!.name;
    final titleIsLatin =
        genus != null ? genusSpoken == null : vernacular == null;
    return InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: plate ? 2 / 3 : 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return GuidePhoto(
                  path: path,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  radius: 10,
                  fit: plate ? BoxFit.contain : BoxFit.cover,
                  background: plate ? _plateGround : colors.paper2,
                );
              },
            ),
          ),
          const SizedBox(height: 7),
          if (entry.mark != null)
            Text(
              entry.mark!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: GuideType.serif,
                fontWeight: FontWeight.w500,
                fontSize: 16,
                height: 1.15,
                color: colors.madder,
              ),
            )
          else if (entry.year != null && entry.year != 0)
            Text(
              '${entry.year}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: GuideType.serif,
                fontWeight: FontWeight.w500,
                fontSize: 16,
                height: 1.15,
                color: colors.madder,
              ),
            ),
          if (thisYear)
            Text(
              strings.guide_this_year.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 0.6,
                fontWeight: FontWeight.w600,
                color: colors.madder,
              ),
            ),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: titleIsLatin
                ? GuideType.latin(colors).copyWith(fontSize: 16, height: 1.15)
                : TextStyle(
                    fontFamily: GuideType.serif,
                    fontWeight: FontWeight.w500,
                    fontSize: 16,
                    height: 1.15,
                    color: colors.ink,
                  ),
          ),
          if (genusSpoken != null)
            Text(
              genus!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GuideType.latin(colors).copyWith(
                fontSize: 13,
                height: 1.2,
                color: colors.ink3,
              ),
            ),
          if (genus != null)
            Text(
              strings.taxonomy_genus,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, height: 1.2, color: colors.ink3),
            )
          else if (vernacular != null)
            Text(
              plant!.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GuideType.latin(colors).copyWith(
                fontSize: 13,
                height: 1.2,
                color: colors.ink3,
              ),
            ),
          if (seen)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                strings.guide_seen_mark,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.moss,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DateHeader extends StatelessWidget {
  final GuideNewDay day;
  final bool first;

  const _DateHeader({required this.day, required this.first});

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    final strings = S.of(context);
    final date = day.date;
    final label = date == null
        ? day.dateKey
        : guideNewDayLabel(
            Localizations.localeOf(context).toString(),
            date,
            todayLabel: strings.guide_new_today,
            yesterdayLabel: strings.guide_new_yesterday,
          );
    return GuideFoldLeading(
      originX: 20,
      child: (context) => Padding(
        padding: EdgeInsets.only(top: first ? 4 : 10, bottom: 8),
        child: Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 1,
            fontWeight: FontWeight.w600,
            color: colors.ink3,
          ),
        ),
      ),
    );
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Center(
        child: CircularProgressIndicator(
          color: GuideColors.of(context).moss,
        ),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  final VoidCallback onRetry;

  const _Retry({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final colors = GuideColors.of(context);
    final strings = S.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Text(
            strings.guide_results_failed,
            style: TextStyle(color: colors.ink2),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: onRetry,
            child: Text(strings.guide_results_retry),
          ),
        ],
      ),
    );
  }
}
