import 'dart:io';

import 'package:abherbs_flutter/data/guide_results.dart';
import 'package:abherbs_flutter/data/guide_sync.dart';
import 'package:abherbs_flutter/data/utils.dart';
import 'package:abherbs_flutter/generated/l10n.dart';
import 'package:abherbs_flutter/search/guide_search.dart';
import 'package:abherbs_flutter/shell/guide_actions.dart';
import 'package:abherbs_flutter/shell/guide_links.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const name = 'Bellis perennis';

  test('a shared species url round-trips to the Latin name', () {
    final languages = <String>['en', 'nb', ...webPathLanguages];
    for (final lang in languages) {
      final uri = Uri.parse(webPlantUrl(name, lang));
      expect(plantNameFromSharedUrl(uri), name, reason: lang);
      expect(genusNameFromSharedUrl(uri), isNull, reason: lang);
      expect(familyNameFromSharedUrl(uri), isNull, reason: lang);
    }
  });

  test('a shared genus url round-trips to the genus', () {
    const genus = 'Bellis';
    final languages = <String>['en', 'nb', ...webPathLanguages];
    for (final lang in languages) {
      final uri = Uri.parse(webGenusUrl(genus, lang));
      expect(genusNameFromSharedUrl(uri), genus, reason: lang);
      expect(plantNameFromSharedUrl(uri), isNull, reason: lang);
      expect(familyNameFromSharedUrl(uri), isNull, reason: lang);
    }
    expect(
      genusNameFromSharedUrl(Uri.parse(
        'https://abherbs-backend.web.app/genus/Bellis/?lang=de',
      )),
      genus,
    );
    expect(
      genusNameFromSharedUrl(Uri.parse(
        'https://whatsthatflower.com/genus/%C3%97%20Elyhordeum/',
      )),
      '× Elyhordeum',
    );
  });

  test('a hybrid name keeps its multiplication sign', () {
    const hybrid = 'Citrus × aurantium';
    expect(
      plantNameFromSharedUrl(Uri.parse(webPlantUrl(hybrid, 'en'))),
      hybrid,
    );
  });

  test('the firebase host and a query language still open the species', () {
    expect(
      plantNameFromSharedUrl(Uri.parse(
        'https://abherbs-backend.web.app/plant/Bellis%20perennis/?lang=de',
      )),
      name,
    );
    expect(
      plantNameFromSharedUrl(Uri.parse(
        'https://whatsthatflower.com/en/plant/Bellis%20perennis/',
      )),
      name,
    );
  });

  test('a shared family url round-trips to the family', () {
    const family = 'Rosaceae';
    final languages = <String>['en', 'nb', ...webPathLanguages];
    for (final lang in languages) {
      final uri = Uri.parse(webFamilyUrl(family, lang));
      expect(familyNameFromSharedUrl(uri), family, reason: lang);
      expect(plantNameFromSharedUrl(uri), isNull, reason: lang);
      expect(genusNameFromSharedUrl(uri), isNull, reason: lang);
    }
    expect(
      familyNameFromSharedUrl(Uri.parse(
        'https://abherbs-backend.web.app/family/Rosaceae/?lang=de',
      )),
      family,
    );
  });

  test('a genus list path comes from the genus node', () {
    const path = 'APG IV_v3/Eukaryota/Asterales/Asteraceae/Bellis/list';
    final apg = {
      'Eukaryota': {
        'type': 'Regnum',
        'Asterales': {
          'type': 'Ordo',
          'Asteraceae': {
            'type': 'Familia',
            'list': true,
            'Bellis': {
              'type': 'Genus',
              'list': {'0': 1},
              'Bellis': {
                'type': 'Subgenus',
                'list': {'0': 1},
              },
            },
          },
        },
      },
    };
    expect(genusListPathFromApg(apg, 'Bellis'), path);
    expect(genusListPathFromApg(apg, 'bellis'), path);
    expect(genusListPathFromApg(apg, 'Asteraceae'), isNull);
    expect(genusListPathFromPhoto({'count': 4, 'path': path}, 'Bellis'), path);
    expect(
      genusListPathFromPhoto({'count': 1, 'path': 'Bellis perennis'}, 'Bellis'),
      isNull,
    );
    expect(
      genusListPathFromPhoto({
        'count': 1,
        'path': 'APG IV_v3/Eukaryota/Asterales/Asteraceae/list',
      }, 'Bellis'),
      isNull,
    );
    const familyPath = 'APG IV_v3/Eukaryota/Asterales/Asteraceae/list';
    expect(familyListPathFromApg(apg, 'Asteraceae'), familyPath);
    expect(familyListPathFromApg(apg, 'asteraceae'), familyPath);
    expect(familyListPathFromApg(apg, 'Bellis'), isNull);
    expect(
      familyListPathFromPhoto({'count': 4, 'path': familyPath}, 'Asteraceae'),
      familyPath,
    );
    expect(
      familyListPathFromPhoto({'count': 1, 'path': path}, 'Asteraceae'),
      isNull,
    );
  });

  test('other pages and hosts stay in the browser', () {
    expect(
      plantNameFromSharedUrl(
        Uri.parse('https://whatsthatflower.com/family/Rosaceae/'),
      ),
      isNull,
    );
    expect(
      plantNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/de/')),
      isNull,
    );
    expect(
      plantNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/plant/')),
      isNull,
    );
    expect(
      genusNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/genus/')),
      isNull,
    );
    expect(
      genusNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/de/genus/')),
      isNull,
    );
    expect(
      genusNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/genera/')),
      isNull,
    );
    expect(
      genusNameFromSharedUrl(
        Uri.parse('https://whatsthatflower.com/family/Rosaceae/'),
      ),
      isNull,
    );
    expect(
      familyNameFromSharedUrl(Uri.parse('https://whatsthatflower.com/family/')),
      isNull,
    );
    expect(
      familyNameFromSharedUrl(
        Uri.parse('https://whatsthatflower.com/de/family/'),
      ),
      isNull,
    );
    expect(
      familyNameFromSharedUrl(
        Uri.parse('https://whatsthatflower.com/families/'),
      ),
      isNull,
    );
    expect(
      familyNameFromSharedUrl(
        Uri.parse('https://whatsthatflower.com/genus/Bellis/'),
      ),
      isNull,
    );
    expect(
      plantNameFromSharedUrl(
        Uri.parse('https://www.whatsthatflower.com/plant/Bellis%20perennis/'),
      ),
      isNull,
    );
    expect(
      plantNameFromSharedUrl(
        Uri.parse('https://example.com/plant/Bellis%20perennis/'),
      ),
      isNull,
    );
    expect(
      plantNameFromSharedUrl(
        Uri.parse('http://whatsthatflower.com/plant/Bellis%20perennis/'),
      ),
      isNull,
    );
  });

  test('android claims every indexed species, genus, and family path', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest.contains('android:launchMode="singleTask"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/plant/"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/en/plant/"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/genus/"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/en/genus/"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/family/"'), isTrue);
    expect(manifest.contains('android:pathPrefix="/en/family/"'), isTrue);
    expect(
      RegExp(
        'android:name="flutter_deeplinking_enabled"'
        '\\s+android:value="false"',
      ).hasMatch(manifest),
      isTrue,
    );
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist.contains('<key>FlutterDeepLinkingEnabled</key>'), isTrue);
    expect(
      plist.contains('<key>FlutterDeepLinkingEnabled</key>\n\t<false/>'),
      isTrue,
    );
    expect(
      plist.contains('<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>'),
      isFalse,
    );
    expect(
      plist.contains('<key>NSLocationAlwaysUsageDescription</key>'),
      isFalse,
    );
    for (final lang in webPathLanguages) {
      expect(
        manifest.contains('android:pathPrefix="/$lang/plant/"'),
        isTrue,
        reason: lang,
      );
      expect(
        manifest.contains('android:pathPrefix="/$lang/genus/"'),
        isTrue,
        reason: lang,
      );
      expect(
        manifest.contains('android:pathPrefix="/$lang/family/"'),
        isTrue,
        reason: lang,
      );
    }
  });

  test('offline shared genus and family lookup reads stored APG on cold start',
      () async {
    resetGuideSyncForTest();
    debugResetGuideApgLists();
    addTearDown(debugResetGuideApgLists);
    final apg = {
      'Eukaryota': {
        'type': 'Regnum',
        'Asterales': {
          'type': 'Ordo',
          'Asteraceae': {
            'type': 'Familia',
            'list': {'0': 1},
            'Bellis': {
              'type': 'Genus',
              'list': {'0': 1},
            },
          },
        },
      },
    };
    var photoReads = 0;
    var apgReads = 0;
    final genusPath = await loadGuideGenusListPath(
      'Bellis',
      phoneOnly: () async => true,
      readPhoto: (_) async {
        photoReads++;
        return null;
      },
      readApg: () async {
        apgReads++;
        return apg;
      },
    );
    final familyPath = await loadGuideFamilyListPath(
      'Asteraceae',
      phoneOnly: () async => true,
      readPhoto: (_) async {
        photoReads++;
        return null;
      },
      readApg: () async {
        apgReads++;
        return apg;
      },
    );
    expect(photoReads, 0);
    expect(apgReads, 2);
    expect(genusPath, 'APG IV_v3/Eukaryota/Asterales/Asteraceae/Bellis/list');
    expect(familyPath, 'APG IV_v3/Eukaryota/Asterales/Asteraceae/list');
  });

  test('shared taxon lookup rethrows network failures and empty APG reads',
      () async {
    resetGuideSyncForTest();
    debugResetGuideApgLists();
    addTearDown(debugResetGuideApgLists);
    await expectLater(
      loadGuideGenusListPath(
        'Bellis',
        phoneOnly: () async => false,
        readPhoto: (_) async => throw Exception('offline'),
        readApg: () async => throw Exception('timeout'),
      ),
      throwsException,
    );
    await expectLater(
      loadGuideGenusListPath(
        'Bellis',
        phoneOnly: () async => false,
        readPhoto: (_) async => throw Exception('offline'),
        readApg: () async => {'Eukaryota': {'type': 'Regnum'}},
      ),
      throwsException,
    );
    expect(
      await loadGuideGenusListPath(
        'Bellis',
        phoneOnly: () async => false,
        readPhoto: (_) async => throw Exception('offline'),
        readApg: () async => {
          'Eukaryota': {
            'type': 'Regnum',
            'Asteraceae': {
              'type': 'Familia',
              'list': {'0': 1},
              'Bellis': {
                'type': 'Genus',
                'list': {'0': 1},
              },
            },
          },
        },
      ),
      'APG IV_v3/Eukaryota/Asteraceae/Bellis/list',
    );
    expect(
      genusListPathFromPhoto(
        {
          'path':
              'APG IV_v3/Eukaryota/Asparagales/Asphodelaceae /Asphodeloideae/Aloe/list',
        },
        'Aloe',
      ),
      'APG IV_v3/Eukaryota/Asparagales/Asphodelaceae/Asphodeloideae/Aloe/list',
    );
    await expectLater(
      loadGuideFamilyListPath(
        'Asteraceae',
        phoneOnly: () async => true,
        readApg: () async => null,
      ),
      throwsStateError,
    );
  });

  testWidgets('unresolved shared genus and family links show feedback',
      (tester) async {
    final opened = <(String, GuideTaxonRank)>[];
    late BuildContext hostContext;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          S.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: S.delegate.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) {
              hostContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pump();

    await openGuideSharedGenus(
      hostContext,
      'UnknownGenus',
      loadPath: (_) async => null,
      openTaxon: (_, path, rank) => opened.add((path, rank)),
    );
    await tester.pump();
    expect(opened, isEmpty);
    expect(find.text('Not in the book.'), findsOneWidget);

    ScaffoldMessenger.of(hostContext).clearSnackBars();
    await tester.pump();

    await openGuideSharedFamily(
      hostContext,
      'UnknownFamily',
      loadPath: (_) async => null,
      openTaxon: (_, path, rank) => opened.add((path, rank)),
    );
    await tester.pump();
    expect(opened, isEmpty);
    expect(find.text('Not in the book.'), findsOneWidget);

    ScaffoldMessenger.of(hostContext).clearSnackBars();
    await tester.pump();

    await openGuideSharedGenus(
      hostContext,
      'Bellis',
      loadPath: (_) async => throw Exception('timeout'),
      openTaxon: (_, path, rank) => opened.add((path, rank)),
    );
    await tester.pump();
    expect(opened, isEmpty);
    expect(find.text('Couldn’t load these plants'), findsOneWidget);
    expect(find.text('Not in the book.'), findsNothing);

    await openGuideSharedFamily(
      hostContext,
      'Asteraceae',
      loadPath: (_) async => 'APG IV_v3/Eukaryota/Asterales/Asteraceae/list',
      openTaxon: (_, path, rank) => opened.add((path, rank)),
    );
    expect(
      opened,
      [('APG IV_v3/Eukaryota/Asterales/Asteraceae/list', GuideTaxonRank.family)],
    );
  });
}
