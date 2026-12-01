import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';

/// Routeur espion : retient les routes poussées (le reste de l'API n'est pas utilisé). À poser au-dessus de
/// l'app de test avec [withSpyRouter] pour qu'un tap sur un bandeau « Passez Premium » ne parte pas dans le vide.
class SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget withSpyRouter(SpyRouter spy, Widget child) => StackRouterScope(controller: spy, stateHash: 0, child: child);
