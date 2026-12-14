import 'package:flutter/widgets.dart';

class BattleLabels {
  const BattleLabels(this.language);

  final String language;

  static BattleLabels of(BuildContext context) =>
      BattleLabels(Localizations.localeOf(context).languageCode);

  String _text(String tr, String en, String de, String fr, String es) =>
      switch (language) {
        'tr' => tr,
        'de' => de,
        'fr' => fr,
        'es' => es,
        _ => en,
      };

  String get invitation => _text(
    'Battle daveti',
    'Battle invitation',
    'Battle-Einladung',
    'Invitation Battle',
    'Invitación Battle',
  );

  String get result => _text(
    'Battle sonucu',
    'Battle result',
    'Battle-Ergebnis',
    'Résultat Battle',
    'Resultado Battle',
  );

  String get openBattle => _text(
    'Battle ekranını aç',
    'Open Battle',
    'Battle öffnen',
    'Ouvrir Battle',
    'Abrir Battle',
  );

  String get invalidMessage => _text(
    'Battle bilgisi kullanılamıyor.',
    'Battle information unavailable.',
    'Battle-Informationen nicht verfügbar.',
    'Informations Battle indisponibles.',
    'Información Battle no disponible.',
  );

  String get rematch =>
      _text('Rövanş', 'Rematch', 'Revanche', 'Revanche', 'Revancha');

  String matchType(String type) => switch (type) {
    'ranked' => _text(
      'Dereceli',
      'Ranked',
      'Rangliste',
      'Classé',
      'Clasificatoria',
    ),
    'friendly' => _text(
      'Arkadaş maçı',
      'Friendly',
      'Freundschaftsspiel',
      'Amical',
      'Amistosa',
    ),
    'rankedFriendly' => _text(
      'Dereceli arkadaş maçı',
      'Ranked friendly',
      'Gewertetes Freundschaftsspiel',
      'Amical classé',
      'Amistosa clasificatoria',
    ),
    _ => type,
  };
}
