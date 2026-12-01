import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';

/// Sous-collection des entrées de carte (spec carte des vins §2.1).
const String kWineListCollection = 'wineList';

/// Un vin DE LA CARTE d'un établissement : prix, ordre et photo propres à cette carte. L'identité du vin
/// reste dans le catalogue `wines` (`wineId`), partagé entre établissements.
class WineEntry {
  final String id, wineId, name, region, appellation, country;
  final double? glassPrice, bottlePrice;
  final String? image;
  final int rank;

  const WineEntry({
    required this.id,
    this.wineId = '',
    required this.name,
    this.region = '',
    this.appellation = '',
    this.country = '',
    this.glassPrice,
    this.bottlePrice,
    this.image,
    required this.rank,
  });

  factory WineEntry.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => WineEntry.fromMap(doc.id, doc.data() ?? const {});

  /// Lecture tolérante : un champ manquant ou mal typé ne fait jamais lever.
  factory WineEntry.fromMap(String id, Map<String, dynamic> data) => WineEntry(
        id: id,
        wineId: _str(data['wineId']),
        name: _str(data['name']),
        region: _str(data['region']),
        appellation: _str(data['appellation']),
        country: _str(data['country']),
        glassPrice: _price(data['glassPrice']),
        bottlePrice: _price(data['bottlePrice']),
        image: _str(data['image']).isEmpty ? null : _str(data['image']),
        rank: data['rank'] is num ? (data['rank'] as num).toInt() : 0,
      );

  /// Vue « vin » pour les widgets de commun (`WsWineRow`) : même rendu que l'ancienne lecture de `wines`.
  WineModel toWineModel(String establishmentId) => WineModel(
        id: wineId.isEmpty ? id : wineId,
        name: name,
        region: region,
        appellation: appellation,
        country: country,
        glassPrice: glassPrice,
        bottlePrice: bottlePrice,
        image: image,
        establishmentIds: [establishmentId],
      );
}

String _str(Object? v) => v is String ? v : '';
double? _price(Object? v) => v is num && v > 0 ? v.toDouble() : null;
