import 'dart:ui' show Rect;

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare_pro/controller/wine_import_files.dart';
import 'package:wineshare_pro/model/wine_entry.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider, wineRepositoryProvider;
import 'package:wineshare_pro/repository/wine_list_repository.dart';

final wineListRepositoryProvider = Provider((_) => WineListRepository());

/// La carte du compte, en temps réel. `null` = le compte n'a pas encore de fiche.
final myWineListProvider = StreamProvider.autoDispose<List<WineEntry>?>((ref) async* {
  final repo = ref.watch(wineListRepositoryProvider);
  final establishment = await ref.watch(myEstablishmentProvider.future);
  if (establishment == null) {
    yield null;
    return;
  }
  yield* repo.watch(establishment.id);
});

/// Catalogue pour les suggestions de l'intitulé (même source que la publication client).
final wineCatalogProvider = FutureProvider.autoDispose<List<WineModel>>((ref) => ref.watch(wineRepositoryProvider).fetchAll());

/// Fichier choisi pour l'import. `bytes` `null` = fichier de plus de 1 Mo, non lu.
typedef PickedCsv = ({String name, List<int>? bytes});

/// Accès aux fichiers de l'import, injectable : les tests ne touchent pas aux canaux natifs.
/// `null` = sélection annulée.
final wineCsvPickerProvider = Provider<Future<PickedCsv?> Function()>((_) => pickWineCsv);

/// Partage du fichier modèle ; l'origine ancre la feuille de partage (iPad).
final wineTemplateSharerProvider = Provider<Future<void> Function(Rect? origin)>((_) => shareWineTemplate);
