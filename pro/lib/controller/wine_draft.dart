import 'dart:io';

import 'package:commun/commun.dart';

import '../model/wine_entry.dart';
import '../util/wine_display.dart';

enum WineField { glassPrice, bottlePrice, prices }

/// Brouillon du formulaire « Ajouter / Modifier un vin ». Immuable, validation pure : [canSubmit] sans
/// message (bouton inactif), [errors] pour les valeurs saisies incohérentes.
class WineDraft {
  final String name, glassPrice, bottlePrice, region, country, appellation;

  /// Vin du catalogue lié (suggestion choisie, ou entrée modifiée). `null` = vin inconnu à créer.
  final String? wineId;
  final File? newImage;
  final String? imageUrl;
  final bool isEdit, pricesTouched;

  const WineDraft({
    this.name = '',
    this.glassPrice = '',
    this.bottlePrice = '',
    this.region = '',
    this.country = 'FR',
    this.appellation = '',
    this.wineId,
    this.newImage,
    this.imageUrl,
    this.isEdit = false,
    this.pricesTouched = false,
  });

  factory WineDraft.fromEntry(WineEntry? e) => e == null
      ? const WineDraft()
      : WineDraft(
          name: e.name,
          glassPrice: e.glassPrice == null ? '' : _fmt(e.glassPrice!),
          bottlePrice: e.bottlePrice == null ? '' : _fmt(e.bottlePrice!),
          region: splitRegion(e.region, e.country),
          country: e.country,
          appellation: e.appellation,
          wineId: e.wineId.isEmpty ? null : e.wineId,
          imageUrl: e.image,
          isEdit: true,
        );

  WineDraft copyWith({String? name, String? glassPrice, String? bottlePrice, String? region, String? country, String? appellation, File? newImage, bool? pricesTouched}) =>
      WineDraft(
        name: name ?? this.name,
        glassPrice: glassPrice ?? this.glassPrice,
        bottlePrice: bottlePrice ?? this.bottlePrice,
        region: region ?? this.region,
        country: country ?? this.country,
        appellation: appellation ?? this.appellation,
        wineId: wineId,
        newImage: newImage ?? this.newImage,
        imageUrl: imageUrl,
        isEdit: isEdit,
        pricesTouched: pricesTouched ?? this.pricesTouched,
      );

  /// Saisie de l'intitulé : à la création, s'éloigner du nom suggéré délie le vin du catalogue ; en
  /// modification, l'entrée garde son vin (renommer ne touche pas le catalogue, spec §2.2).
  WineDraft withName(String value) {
    final d = copyWith(name: value);
    return isEdit || wineId == null || value == name ? d : d._unlinked();
  }

  /// Suggestion choisie : lie le vin et remplit les champs encore vides.
  WineDraft linkTo(WineModel w) => WineDraft(
        name: w.name,
        glassPrice: glassPrice,
        bottlePrice: bottlePrice,
        region: region.isEmpty ? splitRegion(w.region, w.country) : region,
        // Pays repris avec la région, « Autre » (« ») compris : sinon « Tokaj » deviendrait « Tokaj, France ».
        country: region.isEmpty ? w.country : country,
        appellation: appellation.isEmpty ? w.appellation : appellation,
        wineId: w.id,
        newImage: newImage,
        imageUrl: imageUrl ?? w.image,
        isEdit: isEdit,
        pricesTouched: pricesTouched,
      );

  /// Croix de la vignette : ni nouvelle photo, ni photo en ligne.
  WineDraft withoutImage() => WineDraft(
      name: name, glassPrice: glassPrice, bottlePrice: bottlePrice, region: region, country: country,
      appellation: appellation, wineId: wineId, isEdit: isEdit, pricesTouched: pricesTouched);

  WineDraft _unlinked() => WineDraft(
      name: name, glassPrice: glassPrice, bottlePrice: bottlePrice, region: region, country: country,
      appellation: appellation, newImage: newImage, imageUrl: imageUrl, isEdit: isEdit, pricesTouched: pricesTouched);

  double? get glass => _num(glassPrice);
  double? get bottle => _num(bottlePrice);

  bool get canSubmit =>
      name.trim().isNotEmpty && region.trim().isNotEmpty && (glass != null || bottle != null) && errors.isEmpty;

  Map<WineField, String> get errors => {
        if (glassPrice.trim().isNotEmpty && (glass == null || glass! <= 0)) WineField.glassPrice: 'app.wines.form.errors.price',
        if (bottlePrice.trim().isNotEmpty && (bottle == null || bottle! <= 0)) WineField.bottlePrice: 'app.wines.form.errors.price',
        if (pricesTouched && glassPrice.trim().isEmpty && bottlePrice.trim().isEmpty) WineField.prices: 'app.wines.form.errors.prices',
      };

  /// Champs de la liste blanche. Les deux prix sont TOUJOURS émis : `null` efface un prix retiré en
  /// modification ; l'image aussi, en modification seulement (photo retirée par la croix).
  Map<String, dynamic> toFields({String? imageUrl}) {
    final image = imageUrl ?? this.imageUrl;
    return {
      'name': name.trim(),
      'region': composeRegion(region, country),
      'appellation': appellation.trim(),
      'country': country,
      'glassPrice': glass,
      'bottlePrice': bottle,
      if (image != null || isEdit) 'image': image,
    };
  }

  bool sameAs(WineDraft o) =>
      name == o.name && glassPrice == o.glassPrice && bottlePrice == o.bottlePrice && region == o.region &&
      country == o.country && appellation == o.appellation && newImage?.path == o.newImage?.path && imageUrl == o.imageUrl;
}

// Valeurs finies seulement : « NaN », « Infinity » et « 1e999 » passent `tryParse` mais ne sont pas des prix.
double? _num(String s) {
  final v = double.tryParse(s.trim().replaceAll(',', '.'));
  return v != null && v.isFinite ? v : null;
}
String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toString().replaceAll('.', ',');
