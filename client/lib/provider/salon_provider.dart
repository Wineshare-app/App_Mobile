import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';

final salonRepositoryProvider = Provider((_) => SalonRepository());

/// Les salons publiés, en cours d'abord. Une erreur de lecture ne doit rien casser autour : la liste reste vide.
final salonsProvider = StreamProvider.autoDispose<List<SalonModel>>((ref) => ref.watch(salonRepositoryProvider).watchVisible().map((s) => sortSalons(s, DateTime.now())));
