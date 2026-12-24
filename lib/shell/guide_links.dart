import 'package:abherbs_flutter/data/utils.dart';

/// Hosts that share a species, genus, or family page. www is a different site.
const Set<String> sharedLinkHosts = {
  'whatsthatflower.com',
  'abherbs-backend.web.app',
};

/// Latin name from a shared encyclopedia URL, or null when the URL is not
/// a species page.
///
/// English is `/plant/Bellis%20perennis/`. An indexed language is
/// `/de/plant/Bellis%20perennis/`. `?lang=` does not change the name.
String? plantNameFromSharedUrl(Uri uri) {
  return _sharedName(uri, 'plant');
}

/// Latin genus from a shared encyclopedia URL, or null when the URL is not
/// a genus page.
///
/// English is `/genus/Bellis/`. An indexed language is `/de/genus/Bellis/`.
/// The genus index (`/genus/`) is not a genus page.
String? genusNameFromSharedUrl(Uri uri) {
  return _sharedName(uri, 'genus');
}

/// Latin family from a shared encyclopedia URL, or null when the URL is not
/// a family page.
///
/// English is `/family/Rosaceae/`. An indexed language is
/// `/de/family/Rosaceae/`. The family index (`/family/`) is not a family page.
String? familyNameFromSharedUrl(Uri uri) {
  return _sharedName(uri, 'family');
}

String? _sharedName(Uri uri, String kind) {
  if (uri.scheme != 'https') return null;
  if (!sharedLinkHosts.contains(uri.host.toLowerCase())) return null;
  final parts = uri.pathSegments.where((part) => part.isNotEmpty).toList();
  final String raw;
  if (parts.length == 2 && parts[0] == kind) {
    raw = parts[1];
  } else if (parts.length == 3 &&
      parts[1] == kind &&
      _sharedLinkLanguage(parts[0])) {
    raw = parts[2];
  } else {
    return null;
  }
  final name = raw.trim();
  if (name.isEmpty || name.length > 200) return null;
  if (name.contains('/') || name.contains('\\') || name.contains('#')) {
    return null;
  }
  return name;
}

/// APG `…/list` path for [genus] stored on a `search_photo` genus row.
/// A species path, a family path, and a missing path stay closed.
String? genusListPathFromPhoto(dynamic value, String genus) {
  return _namedListPath(value, genus);
}

/// APG `…/list` path for [family] stored on a `search_photo` family row.
/// A species path, a genus path, and a missing path stay closed.
String? familyListPathFromPhoto(dynamic value, String family) {
  return _namedListPath(value, family);
}

String? _namedListPath(dynamic value, String name) {
  if (value is! Map) return null;
  final path = value['path'];
  if (path is! String) return null;
  return _apgListPath(path, name);
}

/// List path of the Genus node named [genus]. A family or subgenus of the
/// same spelling stays closed.
String? genusListPathFromApg(dynamic apg, String genus) {
  return _taxonListPath(apg, genus, 'Genus');
}

/// List path of the Familia node named [family]. A genus or subfamily of the
/// same spelling stays closed.
String? familyListPathFromApg(dynamic apg, String family) {
  return _taxonListPath(apg, family, 'Familia');
}

String? _taxonListPath(dynamic apg, String name, String type) {
  final wanted = name.trim().toLowerCase();
  if (wanted.isEmpty || apg is! Map) return null;
  final root = apg[firebaseRootTaxon];
  if (root is! Map) return null;
  return _taxonInNode(root, '$firebaseAPGIV/', firebaseRootTaxon, wanted, type);
}

String? _taxonInNode(
  Map<dynamic, dynamic> node,
  String path,
  String name,
  String wanted,
  String type,
) {
  if (node[firebaseAPGType] == type &&
      name.toLowerCase() == wanted &&
      node.containsKey(firebaseAttributeList)) {
    return '$path$name/$firebaseAttributeList';
  }
  for (final entry in node.entries) {
    final child = entry.key.toString();
    if (child == firebaseAPGType ||
        child == firebaseAttributeList ||
        child == firebaseAttributeCount ||
        child == firebaseAttributeFreebase) {
      continue;
    }
    final value = entry.value;
    if (value is Map) {
      final found =
          _taxonInNode(value, '$path$name/', child, wanted, type);
      if (found != null) return found;
    }
  }
  return null;
}

String? _apgListPath(String path, String name) {
  final wanted = name.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  if (!path.startsWith('$firebaseAPGIV/')) return null;
  final parts = [
    for (final part in path.split('/'))
      if (part.trim().isNotEmpty) part.trim(),
  ];
  if (parts.length < 3 || parts.last != firebaseAttributeList) return null;
  if (parts[parts.length - 2].toLowerCase() != wanted) return null;
  return parts.join('/');
}

bool _sharedLinkLanguage(String code) {
  return code == languageEnglish || webPathLanguages.contains(code);
}
