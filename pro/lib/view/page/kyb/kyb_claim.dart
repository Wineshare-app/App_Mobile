import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/view/widget/pro_search_field.dart';

/// Premier écran du pro sans dossier : récupérer une fiche déjà sur WineShare, ou créer la sienne. Rien n'est écrit ici ; le
/// choix oriente seulement l'écran suivant (recherche de la fiche, ou formulaire KYB).
class KybChoice extends StatelessWidget {
  final VoidCallback onClaim, onCreate;
  const KybChoice({super.key, required this.onClaim, required this.onCreate});

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sh(12),
        Text('app.kyb.choice.title'.tr(), style: WsText.display(24)),
        sh(8),
        Text('app.kyb.choice.intro'.tr(), style: WsText.bodySecondary),
        sh(24),
        _Option(
          title: 'app.kyb.choice.claim.title'.tr(),
          message: 'app.kyb.choice.claim.message'.tr(),
          onTap: onClaim,
        ),
        sh(14),
        _Option(
          title: 'app.kyb.choice.create.title'.tr(),
          message: 'app.kyb.choice.create.message'.tr(),
          onTap: onCreate,
        ),
        sh(8),
      ],
    ),
  );
}

class _Option extends StatelessWidget {
  final String title, message;
  final VoidCallback onTap;
  const _Option({
    required this.title,
    required this.message,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: Container(
      width: double.infinity,
      padding: EdgeInsets.all(formatWidth(16)),
      decoration: BoxDecoration(
        color: WsColor.white,
        borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
        border: Border.all(color: WsColor.surfaceMuted),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: WsText.bold(16, color: WsColor.navy)),
                sh(6),
                Text(message, style: WsText.bodySecondary),
              ],
            ),
          ),
          sw(8),
          Icon(
            WsGlyphs.chevronRight,
            color: WsColor.navy50,
            size: formatWidth(20),
          ),
        ],
      ),
    ),
  );
}

/// Recherche de la fiche à récupérer parmi les fiches sans propriétaire. La liste est lue une fois ; la saisie la filtre
/// localement, sur le nom, la ville et le code postal (sans accents ni casse), à partir de deux caractères.
class KybClaimSearch extends ConsumerStatefulWidget {
  final ValueChanged<EstablishmentModel> onPicked;
  final VoidCallback onBack, onCreate;
  const KybClaimSearch({
    super.key,
    required this.onPicked,
    required this.onBack,
    required this.onCreate,
  });

  @override
  ConsumerState<KybClaimSearch> createState() => _KybClaimSearchState();
}

class _KybClaimSearchState extends ConsumerState<KybClaimSearch> {
  static const _maxResults = 20;
  String _query = '';

  static List<EstablishmentModel> _filter(
    List<EstablishmentModel> all,
    String query,
  ) {
    final q = normalize(query).trim();
    if (q.length < 2) return const [];
    return all
        .where(
          (e) => normalize('${e.name} ${e.city} ${e.postalCode}').contains(q),
        )
        .take(_maxResults)
        .toList();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: EdgeInsets.symmetric(
          horizontal: formatWidth(WsDimens.hPadding),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            sh(4),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: widget.onBack,
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: formatHeight(8)),
                child: Text('app.kyb.claim.back'.tr(), style: WsText.link),
              ),
            ),
            sh(4),
            Text('app.kyb.claim.title'.tr(), style: WsText.display(24)),
            sh(8),
            Text('app.kyb.claim.intro'.tr(), style: WsText.bodySecondary),
            sh(16),
            ProSearchField(
              hint: 'app.kyb.claim.search-hint'.tr(),
              onChanged: (v) => setState(() => _query = v),
            ),
            sh(12),
          ],
        ),
      ),
      Expanded(child: _results()),
    ],
  );

  Widget _results() {
    final all = ref.watch(claimableEstablishmentsProvider);
    return all.when(
      loading:
          () => const Center(
            child: CircularProgressIndicator(color: WsColor.primary),
          ),
      error:
          (_, _) => WsEmptyState(
            icon: WsGlyphs.infoCircle,
            title: 'app.kyb.error.title'.tr(),
            message: 'app.kyb.error.message'.tr(),
            actionLabel: 'app.kyb.error.retry'.tr(),
            onAction: () => ref.invalidate(claimableEstablishmentsProvider),
          ),
      data: (list) {
        if (normalize(_query).trim().length < 2) {
          return Padding(
            padding: EdgeInsets.symmetric(
              horizontal: formatWidth(WsDimens.hPadding),
            ),
            child: Text(
              'app.kyb.claim.type-more'.tr(),
              style: WsText.bodySecondary,
            ),
          );
        }
        final hits = _filter(list, _query);
        if (hits.isEmpty) {
          return WsEmptyState(
            icon: WsGlyphs.search,
            title: 'app.kyb.claim.none-title'.tr(),
            message: 'app.kyb.claim.none-message'.tr(),
            actionLabel: 'app.kyb.claim.none-action'.tr(),
            onAction: widget.onCreate,
          );
        }
        return ListView.separated(
          padding: EdgeInsets.symmetric(
            horizontal: formatWidth(WsDimens.hPadding),
          ),
          itemCount: hits.length,
          separatorBuilder: (_, _) => sh(10),
          itemBuilder:
              (_, i) => KybClaimTile(
                establishment: hits[i],
                onTap: () => widget.onPicked(hits[i]),
              ),
        );
      },
    );
  }
}

/// Une fiche proposée à la récupération : nom, puis adresse et ville.
class KybClaimTile extends StatelessWidget {
  final EstablishmentModel establishment;
  final VoidCallback onTap;
  const KybClaimTile({
    super.key,
    required this.establishment,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final e = establishment;
    final where = [
      e.address,
      '${e.postalCode} ${e.city}'.trim(),
    ].where((p) => p.trim().isNotEmpty).join(', ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(formatWidth(14)),
        decoration: BoxDecoration(
          color: WsColor.white,
          borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
          border: Border.all(color: WsColor.surfaceMuted),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(e.name, style: WsText.bold(15, color: WsColor.navy)),
            if (where.isNotEmpty) ...[
              sh(4),
              Text(where, style: WsText.bodySecondary),
            ],
          ],
        ),
      ),
    );
  }
}

/// Rappel, en tête du formulaire KYB, de la fiche que le pro demande à récupérer ; « Changer » ramène à la recherche
/// (absent à la nouvelle soumission d'un dossier refusé : la fiche demandée est déjà au dossier).
class KybClaimBanner extends StatelessWidget {
  final String name;
  final VoidCallback? onChange;
  const KybClaimBanner({super.key, required this.name, this.onChange});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: EdgeInsets.all(formatWidth(14)),
    decoration: BoxDecoration(
      color: WsColor.primaryLight,
      borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('app.kyb.claim.banner'.tr(), style: WsText.caption),
              sh(2),
              Text(name, style: WsText.bold(15, color: WsColor.navy)),
            ],
          ),
        ),
        if (onChange != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onChange,
            child: Padding(
              padding: EdgeInsets.all(formatWidth(6)),
              child: Text('app.kyb.claim.change'.tr(), style: WsText.link),
            ),
          ),
      ],
    ),
  );
}
