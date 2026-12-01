import 'dart:io';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/config/algolia.config.dart';
import 'package:wineshare/repository/search_gateway.dart';

/// Délai d'attente de la saisie avant d'interroger la recherche : une nouvelle frappe l'annule,
/// donc pas une requête facturée par frappe.
const Duration kSearchDebounce = Duration(milliseconds: 300);

/// Algolia si l'identifiant d'application ET la clé de recherche sont fournis, sinon le repli. [analytics] :
/// évènements de clic pour le tableau de bord Analytics d'Algolia, coupés sauf `--dart-define=ANALYTICS_ENABLED=true`.
SearchGateway searchGatewayFor(String appId, String searchKey, {bool analytics = const bool.fromEnvironment('ANALYTICS_ENABLED')}) =>
    appId.isEmpty || searchKey.isEmpty
        ? const NoSearchGateway()
        : AlgoliaSearchGateway(
            appId: appId,
            apiKey: searchKey,
            clickAnalytics: analytics,
            analyticsTags: ['client', Platform.operatingSystem],
          );

final searchGatewayProvider = Provider<SearchGateway>((_) => searchGatewayFor(kAlgoliaAppId, kAlgoliaSearchKey));
