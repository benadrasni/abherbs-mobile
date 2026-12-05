import 'package:abherbs_flutter/generated/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('in-app wordmark is the full question', () async {
    const expected = <String, String>{
      'en': 'What’s that flower?',
      'sk_SK': 'Čo to tu kvitne?',
      'cs_CZ': 'Co to tu kvete?',
      'de_DE': 'Welche Blume ist das?',
      'fr_FR': 'Quelle est cette fleur?',
      'pl_PL': 'Co to za kwiat?',
      'es_ES': '¿Qué flor es?',
      'it_IT': 'Che fiore è questo?',
      'pt_PT': 'Que flor é esta?',
      'nl_NL': 'Welke bloem is dit?',
      'ru_RU': 'Что это за цветок?',
      'uk_UA': 'Що це за квітка?',
      'ro_RO': 'Ce este acea floare?',
      'hu_HU': 'Miféle virág is ez?',
      'sv_SE': 'Vad är denna blomma?',
      'da_DK': 'Hvad er denne blomst?',
      'nb_NO': 'Hva er den blomsten?',
      'fi_FI': 'Mikä kukka tämä on?',
      'bg_BG': 'Какво е това цвете?',
      'hr_HR': 'Koji je ovo cvijet?',
      'sr_RS': 'Који је ово цвет?',
      'sl_SI': 'Kaj je ta cvet?',
      'lt_LT': 'Kokia tai gėlė?',
      'lv_LV': 'Kas tas par ziedu?',
      'et_EE': 'Mis lill see on?',
      'tr_TR': 'Bu çiçek nedir?',
      'zh_TW': '那朵花是什麼？',
      'zh_CN': '那朵花是什么？',
      'id_ID': 'Bunga apa itu?',
      'ja_JP': 'この花は何ですか？',
      'ko_KR': '그 꽃은 무엇입니까?',
      'hi_IN': 'वह फूल क्या है?',
      'ar_EG': 'ما اسم هذه الزهرة؟',
      'he_IL': 'מה הפרח הזה?',
      'fa_IR': 'این گل چیست؟',
    };

    for (final entry in expected.entries) {
      final parts = entry.key.split('_');
      final locale = parts.length == 1
          ? Locale(parts[0])
          : Locale(parts[0], parts[1]);
      final strings = await S.load(locale);
      expect(
        strings.guide_brand_lead +
            strings.guide_brand_name +
            strings.guide_brand_tail,
        entry.value,
        reason: entry.key,
      );
    }
  });
}
