import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/util/open_region.dart';
import 'package:wineshare_pro/view/widget/pro_form_parts.dart';

/// Étape avant le formulaire KYB d'un pro sans dossier : le code postal de l'établissement. Dans une zone ouverte
/// ([isOpenPostalCode]), [onOpen] rend la main avec le code. Hors zone, le pro voit « pas encore disponible dans votre
/// région » et peut se pré-inscrire (`proWaitlist/{uid}`) ; il ne peut pas créer de dossier (les règles Firestore le refusent aussi).
/// [initialPostalCode], [initialName] et [initialCity] préremplissent (fiche à récupérer). Aucun journal : données personnelles.
class KybRegionGate extends ConsumerStatefulWidget {
  final String initialPostalCode, initialName, initialCity;
  final ValueChanged<String> onOpen;
  final VoidCallback onBack;
  const KybRegionGate({
    super.key,
    this.initialPostalCode = '',
    this.initialName = '',
    this.initialCity = '',
    required this.onOpen,
    required this.onBack,
  });

  @override
  ConsumerState<KybRegionGate> createState() => _KybRegionGateState();
}

enum _Stage { postal, closed, done }

class _KybRegionGateState extends ConsumerState<KybRegionGate> {
  late final TextEditingController _postal, _name, _city, _email;
  _Stage _stage = _Stage.postal;
  bool _attempted = false, _busy = false;

  @override
  void initState() {
    super.initState();
    _postal = TextEditingController(text: widget.initialPostalCode);
    _name = TextEditingController(text: widget.initialName);
    _city = TextEditingController(text: widget.initialCity);
    _email = TextEditingController(text: ref.read(userProvider).user?.email ?? '');
  }

  @override
  void dispose() {
    _postal.dispose();
    _name.dispose();
    _city.dispose();
    _email.dispose();
    super.dispose();
  }

  bool get _postalValid => normalizePostalCode(_postal.text) != null;
  bool get _nameValid => _name.text.trim().isNotEmpty;
  bool get _emailValid => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim());

  void _next() {
    setState(() => _attempted = true);
    if (!_postalValid) return;
    if (isOpenPostalCode(_postal.text)) {
      widget.onOpen(normalizePostalCode(_postal.text)!);
    } else {
      setState(() {
        _stage = _Stage.closed;
        _attempted = false;
      });
    }
  }

  Future<void> _join() async {
    if (_busy) return;
    final valid = _nameValid && _emailValid;
    setState(() {
      _attempted = true;
      _busy = valid;
    });
    if (!valid) return;
    try {
      final uid = await ref.read(kybUidProvider.future);
      if (uid == null) throw StateError('non connecté');
      await ref.read(kybRepositoryProvider).joinWaitlist(
            uid: uid,
            email: _email.text,
            establishmentName: _name.text,
            postalCode: _postal.text,
            city: _city.text,
          );
      if (mounted) setState(() => _stage = _Stage.done);
    } catch (_) {
      EasyLoading.showError('utils.error-default'.tr());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _field(
    String key,
    TextEditingController c, {
    required bool required,
    required bool error,
    String errorKey = 'missing',
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    TextCapitalization cap = TextCapitalization.words,
  }) =>
      proField(
        'app.kyb.region.$key'.tr(),
        required,
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          proTextField(
            controller: c,
            hint: 'app.kyb.region.$key-hint'.tr(),
            capitalization: cap,
            keyboardType: keyboard,
            inputFormatters: formatters,
            onChanged: (_) => setState(() {}),
          ),
          if (error) ProFieldError('app.kyb.region.errors.$errorKey'.tr()),
        ]),
      );

  Widget _link(String text, VoidCallback onTap) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(padding: EdgeInsets.symmetric(vertical: formatHeight(8)), child: Text(text, style: WsText.link)),
      );

  Widget _scroll(List<Widget> children) => Expanded(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.hPadding)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
        ),
      );

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.done:
        return WsEmptyState(
          icon: WsGlyphs.clock,
          title: 'app.kyb.region.done-title'.tr(),
          message: 'app.kyb.region.done-message'.tr(),
        );
      case _Stage.closed:
        return Column(children: [
          _scroll([
            sh(12),
            Icon(Iconsax.location, size: formatWidth(32), color: WsColor.primary),
            sh(12),
            Text('app.kyb.region.closed-title'.tr(), style: WsText.display(24)),
            sh(8),
            Text('app.kyb.region.closed-message'.tr(namedArgs: {'region': kOpenRegionName}), style: WsText.bodySecondary),
            sh(20),
            _field('name', _name, required: true, error: _attempted && !_nameValid),
            _field('city', _city, required: false, error: false),
            _field('email', _email,
                required: true, error: _attempted && !_emailValid, errorKey: 'email', keyboard: TextInputType.emailAddress, cap: TextCapitalization.none),
            _link('app.kyb.region.change-postal'.tr(), () => setState(() => _stage = _Stage.postal)),
            sh(8),
          ]),
          ProFormFooter(label: 'app.kyb.region.join'.tr(), enabled: !_busy, loading: _busy, onTap: _join),
        ]);
      case _Stage.postal:
        return Column(children: [
          _scroll([
            sh(4),
            _link('app.kyb.claim.back'.tr(), widget.onBack),
            sh(4),
            Text('app.kyb.region.title'.tr(), style: WsText.display(24)),
            sh(8),
            Text('app.kyb.region.intro'.tr(), style: WsText.bodySecondary),
            sh(20),
            _field('postal', _postal,
                required: true,
                error: _attempted && !_postalValid,
                errorKey: 'postal',
                keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(5)]),
            sh(8),
          ]),
          ProFormFooter(label: 'utils.continue'.tr(), enabled: true, loading: false, onTap: _next),
        ]);
    }
  }
}
