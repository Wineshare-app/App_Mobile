import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/provider/publish_provider.dart';
import 'package:wineshare/provider/salon_provider.dart';
import 'package:wineshare/view/widget/salon_widgets.dart';
import 'package:wineshare/view/widget/suggest_establishment_sheet.dart';

enum _Step { choose, search, home }

/// Parcours « lieu » de la publication (maquettes 2, 3 et 4), juste APRÈS le vin, la note et les impressions : « Où dégustez-vous ce vin ? »,
/// « Un autre lieu » (recherche), « À la maison » (caviste d'achat facultatif). Le lieu n'est jamais obligatoire : « Passer cette étape ».
/// Se referme sur `true` quand un choix est posé dans le contrôleur de publication, sur `false`/null si on revient en arrière.
class PublishPlacePage extends HookConsumerWidget {
  const PublishPlacePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = useState(_Step.choose);
    void done() => Navigator.of(context).pop(true);
    void back() => step.value == _Step.choose ? Navigator.of(context).pop(false) : step.value = _Step.choose;

    return PopScope(
      canPop: step.value == _Step.choose,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) step.value = _Step.choose;
      },
      child: Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(title: switch (step.value) {
              _Step.choose => 'app.publish.place.header'.tr(),
              _Step.search => 'app.publish.place.other-header'.tr(),
              _Step.home => 'app.publish.place.home-header'.tr(),
            }, titleStyle: WsText.feedTitle, onBack: back),
            Expanded(
              child: switch (step.value) {
                _Step.choose => _Choose(onSearch: () => step.value = _Step.search, onHome: () => step.value = _Step.home, onDone: done),
                _Step.search => _Search(onDone: done),
                _Step.home => _Home(onDone: done),
              },
            ),
          ]),
        ),
      ),
    );
  }
}

EdgeInsets get _pad => EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding));

Widget _primary(String text, VoidCallback? onTap) => Button(
      text: text, themeName: UiThemeKeys.buttonPrimary, enabled: onTap != null, isLoading: false, showLoader: false, onTap: onTap,
      height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
      decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
      buttonTextStyle: WsText.publishButton,
    );

Widget _secondary(String text, VoidCallback onTap) => Button(
      text: text, themeName: UiThemeKeys.buttonSecondary, onTap: onTap, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
      decoration: BoxDecoration(color: WsColor.formCardBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
      buttonTextStyle: WsText.publishButtonSecondary,
    );

/// Écran 2 : le lieu proposé par la géolocalisation, « Un autre lieu », « À la maison », « Passer cette étape ».
class _Choose extends ConsumerWidget {
  final VoidCallback onSearch, onHome, onDone;
  const _Choose({required this.onSearch, required this.onHome, required this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishControllerProvider);
    final controller = ref.read(publishControllerProvider.notifier);
    final now = DateTime.now();
    // Un salon se tague quand on y est (en cours ou terminé depuis peu), jamais avant son début.
    final salons = (ref.watch(salonsProvider).valueOrNull ?? const <SalonModel>[]).where((s) => s.canBeTagged(now)).toList();
    final near = state.suggested;
    return ListView(padding: _pad, children: [
      sh(16),
      Text('app.publish.place.title'.tr(), style: WsText.display(24)),
      sh(16),
      if (near != null)
        Container(
          padding: EdgeInsets.all(formatWidth(16)),
          decoration: BoxDecoration(color: WsColor.formCardBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), border: Border.all(color: WsColor.formCardBorder)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(WsGlyphs.location, color: WsColor.primaryFeed, size: formatWidth(22)),
            sh(8),
            Text('app.publish.place.you-are-at'.tr(namedArgs: {'name': near.name}), key: const ValueKey('place-suggestion'), style: WsText.formValue),
            sh(4),
            Text(
              [if (near.type.isNotEmpty) near.type, 'app.publish.place.distance'.tr(namedArgs: {'m': '${(state.detectedDistance ?? 0).round()}'})].join(' · '),
              style: WsText.postMeta,
            ),
            sh(14),
            _primary('app.publish.place.yes-here'.tr(), () {
              controller.selectEstablishment(near);
              onDone();
            }),
          ]),
        )
      else if (state.locationUnavailable)
        Text('app.publish.place.location-off'.tr(), style: WsText.bodySecondary),
      sh(12),
      _secondary('app.publish.place.other'.tr(), onSearch),
      sh(10),
      _secondary('app.publish.place.at-home'.tr(), onHome),
      if (salons.isNotEmpty) ...[
        sh(10),
        _secondary('app.publish.place.salon'.tr(), () async {
          final s = await showSalonPicker(context, salons);
          if (s == null) return;
          controller.selectSalon(s);
          onDone();
        }),
      ],
      sh(20),
      Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            controller.selectNoPlace();
            onDone();
          },
          child: Padding(padding: EdgeInsets.all(formatWidth(8)), child: Text('app.publish.place.skip'.tr(), style: WsText.bodySecondary)),
        ),
      ),
    ]);
  }
}

String _norm(String v) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyy';
  final b = StringBuffer();
  for (final c in v.trim().toLowerCase().split('')) {
    final i = from.indexOf(c);
    b.write(i >= 0 ? to[i] : c);
  }
  return b.toString();
}

/// Lieu inscrit sur WineShare : un professionnel l'a revendiqué (propriétaire) ou c'est un partenaire.
bool _claimed(EstablishmentModel e) => e.ownerUid != null || e.partner;

/// Lieux dont le nom ou la ville contient [query], les fiches revendiquées d'abord (« les lieux Pro passent en tête »),
/// puis par distance à [from] quand la position est connue (sinon ordre alphabétique).
List<EstablishmentModel> _filter(List<EstablishmentModel> all, String query, {bool cavistesFirst = false, (double, double)? from}) {
  final q = _norm(query);
  final list = [for (final e in all) if (q.isEmpty || _norm(e.name).contains(q) || _norm(e.city).contains(q)) e];
  int rank(EstablishmentModel e) => (_claimed(e) ? 0 : 2) + (cavistesFirst && _norm(e.type).contains('cav') ? 0 : 1);
  double? dist(EstablishmentModel e) => (from != null && e.lat != null && e.lng != null) ? distanceMeters(from.$1, from.$2, e.lat!, e.lng!) : null;
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    if (r != 0) return r;
    final da = dist(a), db = dist(b);
    if (da != null && db != null) return da.compareTo(db);
    if (da != null) return -1; // distance connue avant distance inconnue
    if (db != null) return 1;
    return a.name.compareTo(b.name);
  });
  return list.take(40).toList();
}

Widget _searchField(TextEditingController c, String hint) => Padding(
      padding: _pad.copyWith(top: formatHeight(8), bottom: formatHeight(8)),
      child: Container(
        decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(16), vertical: formatHeight(12)),
        child: TextField(
          controller: c, style: WsText.formValue,
          decoration: InputDecoration(hintText: hint, hintStyle: WsText.formHint, border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero, icon: const Icon(WsGlyphs.search, color: WsColor.navy65)),
        ),
      ),
    );

/// Écran 3 : recherche de tous les lieux, inscrits ou non. Un lieu non inscrit se choisit quand même.
class _Search extends HookConsumerWidget {
  final VoidCallback onDone;
  const _Search({required this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishControllerProvider);
    final controller = ref.read(publishControllerProvider.notifier);
    final query = useTextEditingController();
    useListenable(query);
    final from = state.lat != null && state.lng != null ? (state.lat!, state.lng!) : null;
    final results = _filter(state.establishments, query.text, from: from);
    final anyUnclaimed = results.any((e) => !_claimed(e));
    return Column(children: [
      _searchField(query, 'app.publish.place.search-hint'.tr()),
      Expanded(
        child: ListView(padding: _pad, children: [
          if (results.isEmpty) Padding(padding: EdgeInsets.symmetric(vertical: formatHeight(24)), child: Center(child: Text('app.publish.picker.empty'.tr(), style: WsText.bodySecondary))),
          for (final e in results)
            ListTile(
              key: ValueKey(e.id), contentPadding: EdgeInsets.zero,
              title: Text(e.name, style: WsText.formValue),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text([
                  if (e.type.isNotEmpty) e.type,
                  if (e.city.isNotEmpty) e.city,
                  if (from != null && e.lat != null && e.lng != null) formatDistance(distanceMeters(from.$1, from.$2, e.lat!, e.lng!)),
                ].join(' · '), style: WsText.postMeta),
                Text(_claimed(e) ? 'app.publish.place.on-wineshare'.tr() : 'app.publish.place.not-on-wineshare'.tr(), style: WsText.postMeta.copyWith(color: _claimed(e) ? WsColor.primaryFeed : WsColor.navy65)),
              ]),
              onTap: () {
                controller.selectEstablishment(e);
                onDone();
              },
            ),
          if (anyUnclaimed)
            Container(
              margin: EdgeInsets.only(top: formatHeight(8)),
              padding: EdgeInsets.all(formatWidth(12)),
              decoration: BoxDecoration(color: WsColor.formCardBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
              child: Text('app.publish.place.identify-anyway'.tr(), style: WsText.postMeta),
            ),
        ]),
      ),
      Padding(
        padding: _pad.copyWith(bottom: formatHeight(16)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () async {
            final sent = await showSuggestEstablishmentSheet(context, initialName: query.text);
            if (!sent) return;
            // Pas encore de fiche : la dégustation part sans lieu, le lieu est signalé à l'équipe qui le référence.
            controller.selectNoPlace();
            onDone();
          },
          child: Padding(padding: EdgeInsets.all(formatWidth(8)), child: Text('app.publish.place.cant-find'.tr(), style: WsText.postPlace, textAlign: TextAlign.center)),
        ),
      ),
    ]);
  }
}

/// Écran 4 : « À la maison ». Rien n'est enregistré du domicile ; seul le caviste d'achat (facultatif) est cliquable sur la publication.
class _Home extends HookConsumerWidget {
  final VoidCallback onDone;
  const _Home({required this.onDone});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(publishControllerProvider);
    final controller = ref.read(publishControllerProvider.notifier);
    final query = useTextEditingController();
    useListenable(query);
    final chosen = useState<EstablishmentModel?>(null);
    final results = query.text.trim().isEmpty ? const <EstablishmentModel>[] : _filter(state.establishments, query.text, cavistesFirst: true);
    final home = 'app.publish.place.home-label'.tr();
    return ListView(padding: _pad, children: [
      sh(16),
      Text('app.publish.place.home-title'.tr(), style: WsText.display(24)),
      sh(8),
      _searchField(query, 'app.publish.place.caviste-hint'.tr()),
      for (final e in results)
        ListTile(
          key: ValueKey(e.id), contentPadding: EdgeInsets.zero, selected: chosen.value?.id == e.id,
          title: Text(e.name, style: WsText.formValue),
          subtitle: Text([if (e.type.isNotEmpty) e.type, if (e.city.isNotEmpty) e.city].join(' · '), style: WsText.postMeta),
          onTap: () {
            chosen.value = e;
            query.clear();
          },
        ),
      sh(8),
      _secondary('app.publish.place.gift'.tr(), () {
        controller.selectAtHome();
        onDone();
      }),
      sh(12),
      Container(
        padding: EdgeInsets.all(formatWidth(12)),
        decoration: BoxDecoration(color: WsColor.formCardBg, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: Text('app.publish.place.home-privacy'.tr(), style: WsText.postMeta),
      ),
      sh(16),
      Text('app.publish.place.preview'.tr(), style: WsText.formLabel),
      sh(6),
      Container(
        padding: EdgeInsets.all(formatWidth(12)),
        decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius)), border: Border.all(color: WsColor.formCardBorder)),
        child: Text.rich(TextSpan(style: WsText.formValue, children: [
          TextSpan(text: '🏠 $home'),
          if (chosen.value != null) ...[
            TextSpan(text: ' · ${'app.publish.place.bought-at'.tr()} '),
            TextSpan(text: chosen.value!.name, style: WsText.postPlace),
          ],
        ])),
      ),
      sh(16),
      _primary('app.publish.place.continue'.tr(), () {
        controller.selectAtHome(boughtAt: chosen.value);
        onDone();
      }),
      sh(16),
    ]);
  }
}
