import 'package:abherbs_flutter/data/utils.dart';

/// Hosts that share a species or genus page. www is a different site.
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
  if (value is! Map) return null;
  final path = value['path'];
  if (path is! String) return null;
  return _apgGenusListPath(path, genus);
}

/// List path of the Genus node named [genus]. A family or subgenus of the
/// same spelling stays closed.
String? genusListPathFromApg(dynamic apg, String genus) {
  final wanted = genus.trim().toLowerCase();
  if (wanted.isEmpty || apg is! Map) return null;
  final root = apg[firebaseRootTaxon];
  if (root is! Map) return null;
  return _genusInNode(root, '$firebaseAPGIV/', firebaseRootTaxon, wanted);
}

String? _genusInNode(
  Map<dynamic, dynamic> node,
  String path,
  String name,
  String wanted,
) {
  if (node[firebaseAPGType] == 'Genus' &&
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
      final found = _genusInNode(value, '$path$name/', child, wanted);
      if (found != null) return found;
    }
  }
  return null;
}

String? _apgGenusListPath(String path, String genus) {
  final wanted = genus.trim().toLowerCase();
  if (wanted.isEmpty) return null;
  if (!path.startsWith('$firebaseAPGIV/')) return null;
  final parts = [
    for (final part in path.split('/'))
      if (part.isNotEmpty) part,
  ];
  if (parts.length < 3 || parts.last != firebaseAttributeList) return null;
  if (parts[parts.length - 2].toLowerCase() != wanted) return null;
  return path;
}

bool _sharedLinkLanguage(String code) {
  return code == languageEnglish || webPathLanguages.contains(code);
}
