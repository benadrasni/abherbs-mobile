import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' show Locale;

import 'package:abherbs_flutter/person/guide_person.dart';
import 'package:abherbs_flutter/person/authentication.dart';
import 'package:abherbs_flutter/data/guide_photo_file.dart';
import 'package:abherbs_flutter/data/guide_results.dart';
import 'package:abherbs_flutter/data/utils.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

const _photoLookupWait = Duration(seconds: 4);

class SearchResult {
  double? confidence;
  int? count;
  String? entityId;
  String? labelInLanguage;
  String? labelLatin;
  String? path;
  Map<String, dynamic>? plantDetails;
  List<dynamic>? similarImages;
  String? commonName;
}

/// Why `identifyPlant` did not call Plant.id.
enum PhotoRefusal {
  signIn,
  noCredits,
  noNames,
  dailyCeiling,
  cooldown,
  repeatPhoto
}

PhotoRefusal? _refusal(String? reason) {
  switch (reason) {
    case 'sign-in':
      return PhotoRefusal.signIn;
    case 'no-credits':
      return PhotoRefusal.noCredits;
    case 'no-names':
      return PhotoRefusal.noNames;
    case 'daily-ceiling':
      return PhotoRefusal.dailyCeiling;
    case 'cooldown':
      return PhotoRefusal.cooldown;
    case 'repeat-photo':
      return PhotoRefusal.repeatPhoto;
  }
  return null;
}

class PhotoIdentification {
  final List<SearchResult> results;
  final PhotoRefusal? refusal;
  final bool failed;

  /// A monthly name was used. A photo that is not a plant is free only for
  /// the first few each month.
  final bool charged;

  /// The guest account spent its one free identification on this photo.
  final bool guestFreeUsed;

  const PhotoIdentification(
    this.results, {
    this.refusal,
    this.failed = false,
    this.charged = false,
    this.guestFreeUsed = false,
  });
}

/// `language` for `identifyPlant`. The region stays on the tag so Traditional
/// Chinese (`zh-TW`) and Portuguese can be mapped to Plant.id's codes.
/// This is also the `users_photo_search` key [_saveLabels] writes.
String plantIdLanguageTag(Locale locale) {
  final country = locale.countryCode;
  if (country == null || country.isEmpty) return locale.languageCode;
  return '${locale.languageCode}-$country';
}

/// `users_photo_search` keys for [locales].
///
/// [_saveLabels] stores [plantIdLanguageTag] (`en`, `en-GB`, `tr-TR`).
/// The store build wrote [Locale.languageCode] at that same level.
List<String> photoSearchLanguageKeys(Iterable<Locale> locales) {
  final keys = <String>{
    for (final locale in locales) ...[
      plantIdLanguageTag(locale),
      locale.languageCode,
    ],
  };
  return keys.toList()..sort();
}

/// Catalog language for a Plant.id tag. `en-US` is `en`, and Bokmål is `no`.
/// `zh-TW` stays on the Traditional catalog. `zh-CN` and `zh-Hans` are
/// Simplified, which has no plant catalog yet.
String catalogLanguageCode(String tag) {
  final parts = tag.split(RegExp(r'[-_]'));
  final base = parts.first;
  if (base == 'zh') {
    final rest = parts.length > 1 ? parts[1].toLowerCase() : '';
    if (rest == 'cn' || rest == 'sg' || rest == 'hans') {
      return languageChineseSimplified;
    }
    return languageChinese;
  }
  return getLanguageCode(base);
}

/// Names a photo through the `identifyPlant` Cloud Function, which holds the
/// Plant.id key and counts the allowance. No results with no refusal means
/// Plant.id found no plant.
///
/// [maxWidth] is the screen width version 8 passed to the photo picker.
/// The bytes are resized to that width before the call.
Future<PhotoIdentification> identifyPlantPhoto({
  required File image,
  required String languageCode,
  required double maxWidth,
  void Function()? onCreditsChanged,
}) async {
  if (Auth.firebaseAuth.currentUser == null) await Auth.startGuest();
  if (Auth.firebaseAuth.currentUser == null) {
    return const PhotoIdentification([], refusal: PhotoRefusal.signIn);
  }
  try {
    final bytes = await jpegForPlantId(
      await image.readAsBytes(),
      maxWidth: maxWidth,
    );
    if (bytes == null) {
      throw StateError('photo location could not be removed');
    }
    final encoded = await Isolate.run(() => base64Encode(bytes));
    final response = await FirebaseFunctions.instance
        .httpsCallable(
      'identifyPlant',
      options: HttpsCallableOptions(timeout: const Duration(seconds: 60)),
    )
        .call({'image': encoded, 'language': languageCode});
    final data = jsonDecode(jsonEncode(response.data)) as Map<String, dynamic>;
    _applyMeter(data);
    onCreditsChanged?.call();
    final results = <SearchResult>[];
    final suggestions = data['suggestions'];
    if (suggestions is List) {
      final catalog = catalogLanguageCode(languageCode);
      final valid = [
        for (final suggestion in suggestions)
          if (suggestion != null) suggestion,
      ];
      results.addAll(
        await Future.wait(
          valid.map((suggestion) => _readSuggestion(suggestion, catalog)),
        ),
      );
    }
    if (results.isNotEmpty) {
      _saveLabels(results, languageCode);
    }
    return PhotoIdentification(
      results,
      charged: data['charged'] == true,
      guestFreeUsed: data['anonymousFreeUsed'] == true,
    );
  } on FirebaseFunctionsException catch (error, stackTrace) {
    final details = error.details;
    final refusal =
        _refusal(details is Map ? details['reason'] : error.message);
    if (error.code == 'resource-exhausted' && refusal != null) {
      if (refusal == PhotoRefusal.noNames) {
        final count = await loadGuideMonthCount();
        guideMonthCount.value = count;
        onCreditsChanged?.call();
      }
      return PhotoIdentification(const [], refusal: refusal);
    }
    FirebaseCrashlytics.instance.recordError(error, stackTrace);
    return const PhotoIdentification([], failed: true);
  } catch (error, stackTrace) {
    FirebaseCrashlytics.instance.recordError(error, stackTrace);
    return const PhotoIdentification([], failed: true);
  }
}

void _applyMeter(Map<String, dynamic> data) {
  if (Auth.appUser == null) return;
  final used = _meterInt(data['namesUsed']);
  final grants = _meterInt(data['adGrants']);
  if (used == null || grants == null) return;
  guideMonthCount.value = GuideMonthCount(namesUsed: used, adGrants: grants);
}

int? _meterInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return null;
}

double? _asDouble(Object? value) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return null;
}

Future<SearchResult> _readSuggestion(
  dynamic suggestion,
  String languageCode, {
  Future<dynamic> Function(String key)? readPhoto,
  Future<dynamic> Function(String code, String species)? readSpeciesLabel,
  Future<dynamic> Function(String code, String taxon)? readTaxonNames,
  Duration timeout = _photoLookupWait,
}) async {
  final plantName = suggestion['plant_details']['scientific_name'] as String;
  final photoKey = plantName.toLowerCase().replaceAll('.', '');
  dynamic photoValue;
  try {
    photoValue = readPhoto != null
        ? await readPhoto(photoKey).timeout(timeout)
        : (await rootReference
                .child('$firebaseSearchPhoto/$photoKey')
                .once()
                .timeout(timeout))
            .snapshot
            .value;
  } catch (error) {
    debugPrint('photo search $plantName: $error');
  }
  final result = SearchResult();
  result.labelLatin = plantName;
  result.entityId = suggestion['id'].toString();
  result.confidence = _asDouble(suggestion['probability']);
  result.plantDetails = suggestion['plant_details'];
  result.similarImages = suggestion['similar_images'];
  final names = suggestion['plant_details']['common_names'];
  result.commonName = names is List && names.isNotEmpty ? names[0] : "";
  if (photoValue is Map) {
    result.count = photoValue['count'];
    final rawPath = photoValue['path'];
    if (rawPath is! String || rawPath.isEmpty) return result;
    result.labelInLanguage = '';
    if (rawPath.contains('/')) {
      result.path = normalizeGuideListPath(rawPath);
      final latin = guideListLatin(result.path!);
      if (latin.isNotEmpty) result.labelLatin = latin;
    } else {
      result.path = rawPath;
      result.labelLatin = rawPath;
      final code = getLanguageCode(languageCode);
      try {
        final labelValue = readSpeciesLabel != null
            ? await readSpeciesLabel(code, result.labelLatin!).timeout(timeout)
            : (await translationsReference
                    .child(code)
                    .child(result.labelLatin!)
                    .child(firebaseAttributeLabel)
                    .once()
                    .timeout(timeout))
                .snapshot
                .value;
        if (labelValue is String) {
          result.labelInLanguage = labelValue;
        }
      } catch (error) {
        debugPrint('photo species label ${result.labelLatin}: $error');
      }
      return result;
    }
    if (translationCache.containsKey(result.labelLatin)) {
      result.labelInLanguage = translationCache[result.labelLatin];
      return result;
    }
    try {
      final taxon = readTaxonNames != null
          ? await readTaxonNames(languageCode, result.labelLatin!)
              .timeout(timeout)
          : (await translationsTaxonomyReference
                  .child(languageCode)
                  .child(result.labelLatin!)
                  .once()
                  .timeout(timeout))
              .snapshot
              .value;
      if (taxon is List && taxon.isNotEmpty) {
        translationCache[result.labelLatin!] = taxon[0];
        result.labelInLanguage = taxon[0];
      }
    } catch (error) {
      debugPrint('photo taxon name ${result.labelLatin}: $error');
    }
  }
  return result;
}

@visibleForTesting
Future<SearchResult> debugReadPhotoSuggestion(
  dynamic suggestion,
  String languageCode, {
  Future<dynamic> Function(String key)? readPhoto,
  Future<dynamic> Function(String code, String species)? readSpeciesLabel,
  Future<dynamic> Function(String code, String taxon)? readTaxonNames,
  Duration timeout = _photoLookupWait,
}) {
  return _readSuggestion(
    suggestion,
    languageCode,
    readPhoto: readPhoto,
    readSpeciesLabel: readSpeciesLabel,
    readTaxonNames: readTaxonNames,
    timeout: timeout,
  );
}

void _saveLabels(List<SearchResult> results, String languageCode) {
  final userId =
      Auth.firebaseAuth.currentUser?.uid ?? firebaseAttributeAnonymous;
  rootReference
      .child(firebaseUsersPhotoSearch)
      .child(languageCode)
      .child(userId)
      .child(DateTime.now().millisecondsSinceEpoch.toString())
      .set(results.map((searchResult) {
        final labelMap = <String, dynamic>{};
        labelMap['entityId'] = searchResult.entityId;
        labelMap['language'] = languageCode;
        labelMap['confidence'] = searchResult.confidence;
        labelMap['plantDetails'] = searchResult.plantDetails;
        labelMap['similarImages'] = searchResult.similarImages;
        if (searchResult.labelLatin != null) {
          labelMap['label_latin'] = searchResult.labelLatin;
        }
        if (searchResult.labelInLanguage != null) {
          labelMap['label_language'] = searchResult.labelInLanguage;
        }
        return labelMap;
      }).toList());
}
