import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/controller/wine_draft.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart' show myEstablishmentProvider;
import 'package:wineshare_pro/provider/wine_list_provider.dart';
import 'package:wineshare_pro/repository/wine_list_repository.dart';
import 'package:wineshare_pro/util/wine_csv.dart';
import 'package:wineshare_pro/view/widget/est_form_shells.dart' show EstDashedBox;
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Nombre de lignes en défaut citées une à une ; les autres sont comptées.
const _kMaxIssueLines = 5;

/// Import d'une carte par fichier CSV (maquette « E2.3 · Importer votre carte ») : modèle à télécharger, zone de
/// choix du fichier, tutoriel pour le convertir avec une IA. Tout ou rien : une ligne en défaut bloque l'import.
class WineImportPage extends ConsumerStatefulWidget {
  const WineImportPage({super.key});

  @override
  ConsumerState<WineImportPage> createState() => _WineImportPageState();
}

class _WineImportPageState extends ConsumerState<WineImportPage> {
  ({String name, WineCsvResult result})? _file;

  /// Vins restant à écrire après un import interrompu ; `null` tant que rien n'a été écrit.
  List<WineDraft>? _remaining;
  bool _importing = false;
  int _done = 0, _runTotal = 1;

  List<WineDraft> get _todo => _remaining ?? _file?.result.wines ?? const [];
  bool get _canImport => _remaining != null ? _remaining!.isNotEmpty : _file?.result.canImport ?? false;

  Future<void> _pick() async {
    if (_importing) return;
    final PickedCsv? picked;
    try {
      picked = await ref.read(wineCsvPickerProvider)();
    } catch (e, st) {
      debugPrint('sélection du CSV impossible: $e\n$st');
      EasyLoading.showError('utils.error-default'.tr());
      return;
    }
    if (picked == null || !mounted) return;
    setState(() {
      _file = (name: picked!.name, result: parseWineCsv(picked.bytes));
      _remaining = null;
    });
  }

  Future<void> _share(BuildContext buttonContext) async {
    // Ancre de la feuille de partage (obligatoire sur iPad).
    final box = buttonContext.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
    try {
      await ref.read(wineTemplateSharerProvider)(origin);
    } catch (e, st) {
      debugPrint('partage du modèle impossible: $e\n$st');
      EasyLoading.showError('utils.error-default'.tr());
    }
  }

  Future<void> _import() async {
    final est = ref.read(myEstablishmentProvider).value;
    final todo = _todo;
    // `_importing` : un second tap écrirait les vins deux fois.
    if (_importing || est == null || !_canImport) return;
    setState(() {
      _importing = true;
      _done = 0;
      _runTotal = todo.length;
    });
    final total = _file!.result.wines.length;
    try {
      await ref.read(wineListRepositoryProvider).createMany(
        [for (final d in todo) d.toFields()],
        establishmentId: est.id,
        onProgress: (n) {
          if (mounted) setState(() => _done = n);
        },
      );
    } on WineImportInterrupted catch (e, st) {
      debugPrint('import interrompu après ${e.done} vins: ${e.cause}\n$st');
      if (!mounted) return;
      final rest = todo.sublist(e.done);
      setState(() {
        _importing = false;
        _remaining = rest;
      });
      final imported = total - rest.length;
      EasyLoading.showError('app.wines.import.interrupted'.plural(imported, namedArgs: {'done': '$imported', 'total': '$total'}));
      return;
    } catch (e, st) {
      debugPrint('import impossible: $e\n$st');
      if (mounted) {
        setState(() => _importing = false);
        EasyLoading.showError('utils.error-default'.tr());
      }
      return;
    }
    // La carte est un flux temps réel : rien à invalider.
    if (!mounted) return;
    EasyLoading.showToast('app.wines.import.done'.plural(total));
    // `pop` et non `maybePop` : ce dernier repasserait par le `PopScope`.
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final est = ref.watch(myEstablishmentProvider).valueOrNull;
    return PopScope(
      canPop: !_importing,
      child: Scaffold(
        backgroundColor: WsColor.feedBackground,
        body: SafeArea(
          child: Column(children: [
            sh(12),
            WsPageHeader(
              title: 'app.wines.import.title'.tr(),
              titleStyle: WsText.feedTitle,
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(formatWidth(WsDimens.hPadding), formatHeight(12), formatWidth(WsDimens.hPadding), formatHeight(24)),
                children: [
                  proField('app.wines.import.template-label'.tr(), false, _template()),
                  proField('app.wines.import.file-label'.tr(), false, _fileZone()),
                  _tutorial(),
                ],
              ),
            ),
          ]),
        ),
        bottomNavigationBar: ProFormFooter(
          label: 'app.wines.import.submit'.tr(),
          enabled: est != null && _canImport && !_importing,
          loading: _importing,
          onTap: _import,
        ),
      ),
    );
  }

  Widget _template() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Builder(
          builder: (buttonContext) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _share(buttonContext),
            child: Container(
              width: double.infinity,
              height: formatHeight(54),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(r(WsDimens.formRadius)),
                border: Border.all(color: WsColor.navy.withValues(alpha: 0.2)),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(WsGlyphs.documentDownload, size: formatWidth(20), color: WsColor.navy),
                sw(8),
                Flexible(child: Text('app.wines.import.template-button'.tr(), style: WsText.semiBold(14, color: WsColor.navy), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            ),
          ),
        ),
        sh(8),
        Text('app.wines.import.template-help'.tr(), style: WsText.formSubtitle),
      ]);

  Widget _fileZone() {
    final file = _file;
    final result = file?.result;
    final issues = result?.issues ?? const [];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      EstDashedBox(
        height: 96,
        onTap: _pick,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(12)),
          child: file == null ? _zoneEmpty() : _zoneFile(file.name, result!),
        ),
      ),
      for (final (line, issue) in issues.take(_kMaxIssueLines)) ProFieldError('app.wines.import.issue.${issue.name}'.tr(args: ['$line'])),
      if (issues.length > _kMaxIssueLines) ProFieldError('app.wines.import.issues-more'.plural(issues.length - _kMaxIssueLines)),
    ]);
  }

  Widget _zoneEmpty() => Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(WsGlyphs.documentUpload, size: formatWidth(24), color: WsColor.primaryFeed),
        sh(4),
        Text('app.wines.import.file-empty'.tr(), style: WsText.medium(12, color: WsColor.navy)),
        sh(4),
        Text('app.wines.import.file-empty-hint'.tr(), style: WsText.formSubtitle),
      ]);

  Widget _zoneFile(String name, WineCsvResult result) {
    final failure = result.failure;
    final ok = failure == null && result.issues.isEmpty;
    final String? message = failure != null
        ? switch (failure) {
            WineCsvFailure.empty => 'app.wines.import.failure.empty'.tr(),
            WineCsvFailure.tooLarge => 'app.wines.import.failure.too-large'.tr(),
            WineCsvFailure.missingColumns => 'app.wines.import.failure.missing-columns'.tr(args: [result.missingColumns.join(', ')]),
            WineCsvFailure.tooManyRows => 'app.wines.import.failure.too-many-rows'.tr(),
            WineCsvFailure.noRows => 'app.wines.import.failure.no-rows'.tr(),
          }
        : null;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(ok ? WsGlyphs.tickCircle : Iconsax.warning_2, size: formatWidth(24), color: ok ? WsColor.primaryFeed : WsColor.danger),
      sh(4),
      Text(name, style: WsText.medium(12, color: WsColor.navy), maxLines: 1, overflow: TextOverflow.ellipsis),
      sh(4),
      if (message != null)
        Text(message, style: WsText.regular(12, color: WsColor.danger), textAlign: TextAlign.center)
      else if (ok && _importing)
        // Compté sur le fichier entier, comme le message d'interruption : une reprise repart de « 2 sur 5 », pas de « 0 sur 3 ».
        Text('app.wines.import.progress'.tr(namedArgs: {'done': '${result.wines.length - _runTotal + _done}', 'total': '${result.wines.length}'}), style: WsText.formSubtitle)
      else if (ok)
        Text(
          (_remaining != null ? 'app.wines.import.file-remaining' : 'app.wines.import.file-ready').plural(_todo.length),
          style: WsText.formSubtitle,
        ),
    ]);
  }

  Widget _tutorial() => Container(
        width: double.infinity,
        padding: EdgeInsets.all(formatWidth(16)),
        decoration: BoxDecoration(color: WsColor.primaryFeed.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(WsGlyphs.sparkles, size: formatWidth(20), color: WsColor.primaryFeed),
            sw(8),
            Expanded(child: Text('app.wines.import.tutorial-title'.tr(), style: WsText.feedTitle)),
          ]),
          sh(4),
          Text('app.wines.import.tutorial-intro'.tr(), style: WsText.regular(12, color: WsColor.textSecondary)),
          for (var i = 1; i <= 3; i++) ...[sh(12), _step(i)],
        ]),
      );

  Widget _step(int n) => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: formatWidth(26),
          height: formatWidth(26),
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: WsColor.primaryFeed, shape: BoxShape.circle),
          child: Text('$n', style: WsText.semiBold(12, color: WsColor.white)),
        ),
        sw(10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: formatHeight(5)), // centre la première ligne sur la pastille
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('app.wines.import.step$n-title'.tr(), style: WsText.medium(12, color: WsColor.navy)),
              Text('app.wines.import.step$n-text'.tr(), style: WsText.regular(12, color: WsColor.textSecondary)),
            ]),
          ),
        ),
      ]);
}
