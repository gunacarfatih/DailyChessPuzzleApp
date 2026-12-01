
class CountryCatalog {
  CountryCatalog._();

  // Backend CountryCodeHelper ile birebir uyumlu ülke kodları.
  static const String _rawCodes =
      'AD AE AF AG AI AL AM AO AQ AR AS AT AU AW AX AZ '
      'BA BB BD BE BF BG BH BI BJ BL BM BN BO BQ BR BS BT BV BW BY BZ '
      'CA CC CD CF CG CH CI CK CL CM CN CO CR CU CV CW CX CY CZ '
      'DE DJ DK DM DO DZ '
      'EC EE EG EH ER ES ET '
      'FI FJ FK FM FO FR '
      'GA GB GD GE GF GG GH GI GL GM GN GP GQ GR GS GT GU GW GY '
      'HK HM HN HR HT HU '
      'ID IE IL IM IN IO IQ IR IS IT '
      'JE JM JO JP '
      'KE KG KH KI KM KN KP KR KW KY KZ '
      'LA LB LC LI LK LR LS LT LU LV LY '
      'MA MC MD ME MF MG MH MK ML MM MN MO MP MQ MR MS MT MU MV MW MX MY MZ '
      'NA NC NE NF NG NI NL NO NP NR NU NZ '
      'OM '
      'PA PE PF PG PH PK PL PM PN PR PS PT PW PY '
      'QA '
      'RE RO RS RU RW '
      'SA SB SC SD SE SG SH SI SJ SK SL SM SN SO SR SS ST SV SX SY SZ '
      'TC TD TF TG TH TJ TK TL TM TN TO TR TT TV TW TZ '
      'UA UG UM US UY UZ '
      'VA VC VE VG VI VN VU '
      'WF WS '
      'YE YT '
      'ZA ZM ZW';

  // Değiştirilemeyen ülke kodu listesi.
  static final List<String> codes = List<String>.unmodifiable(
    _rawCodes.split(' ').where((code) => code.isNotEmpty),
  );

  // Hızlı ülke kodu doğrulaması için Set.
  static final Set<String> _validCodes =
  Set<String>.unmodifiable(codes);

  static final RegExp _countryCodePattern =
  RegExp(r'^[A-Za-z]{2}$');

  // Desteklenen toplam ülke sayısı.
  static int get count => codes.length;

  // Ülke kodunu backend ile aynı kurallara göre normalize eder.
  static String? normalize(String? countryCode) {
    if (countryCode == null) return null;

    final trimmed = countryCode.trim();

    if (trimmed.length != 2 ||
        !_countryCodePattern.hasMatch(trimmed)) {
      return null;
    }

    final normalized = trimmed.toUpperCase();

    return _validCodes.contains(normalized)
        ? normalized
        : null;
  }

  // Ülke kodunun geçerli olup olmadığını kontrol eder.
  static bool isValid(String? countryCode) {
    return normalize(countryCode) != null;
  }

  // ISO ülke kodundan bayrak emojisi üretir.
  static String flagEmoji(String? countryCode) {
    final normalized = normalize(countryCode);

    if (normalized == null) return '🌐';

    const regionalIndicatorA = 0x1F1E6;
    const asciiA = 0x41;

    return String.fromCharCodes(
      normalized.codeUnits.map(
            (code) => regionalIndicatorA + code - asciiA,
      ),
    );
  }
}
