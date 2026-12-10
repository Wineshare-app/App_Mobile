import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/repository/establishment_suggestion_repository.dart';
import 'package:wineshare/util/require_login.dart';

/// « Suggérer un établissement » : un lieu absent de l'annuaire, proposé à l'équipe qui le référencera. Ouverte depuis la publication
/// et depuis l'exploration. Renvoie `true` si la suggestion est partie.
Future<bool> showSuggestEstablishmentSheet(BuildContext context, {String initialName = '', EstablishmentSuggestionRepository? repository}) async {
  if (!await requireLogin(context) || !context.mounted) return false;
  final sent = await showWsBottomSheet<bool>(
    context,
    title: 'app.suggest.title'.tr(),
    child: _SuggestForm(initialName: initialName, repository: repository ?? EstablishmentSuggestionRepository()),
  );
  return sent ?? false;
}

class _SuggestForm extends HookWidget {
  final String initialName;
  final EstablishmentSuggestionRepository repository;
  const _SuggestForm({required this.initialName, required this.repository});

  @override
  Widget build(BuildContext context) {
    final name = useTextEditingController(text: initialName);
    final city = useTextEditingController();
    final address = useTextEditingController();
    final note = useTextEditingController();
    final busy = useState(false);
    final type = useState<String?>(null);
    useListenable(name);

    Future<void> send() async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null || busy.value) return;
      busy.value = true;
      try {
        await repository.suggest(uid: uid, name: name.text, city: city.text, address: address.text, type: type.value, note: note.text);
        EasyLoading.showSuccess('app.suggest.sent'.tr());
        if (context.mounted) Navigator.of(context).pop(true);
      } catch (_) {
        busy.value = false;
        EasyLoading.showError('app.suggest.error'.tr());
      }
    }

    Widget field(TextEditingController c, String hint, {int lines = 1}) => Padding(
          padding: EdgeInsets.only(bottom: formatHeight(10)),
          child: Container(
            decoration: BoxDecoration(color: WsColor.white, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            padding: EdgeInsets.symmetric(horizontal: formatWidth(16), vertical: formatHeight(12)),
            child: TextField(
              controller: c, minLines: lines, maxLines: lines, style: WsText.formValue, textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(hintText: hint, hintStyle: WsText.formHint, border: InputBorder.none, isDense: true, contentPadding: EdgeInsets.zero),
            ),
          ),
        );

    return Flexible(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('app.suggest.message'.tr(), style: WsText.bodySecondary),
          sh(14),
          field(name, 'app.suggest.name'.tr()),
          Padding(
            padding: EdgeInsets.only(bottom: formatHeight(10)),
            child: Wrap(spacing: formatWidth(8), children: [
              for (final t in const ['bar à vin', 'caviste'])
                ChoiceChip(label: Text(t == 'caviste' ? 'app.suggest.caviste'.tr() : 'app.suggest.bar'.tr()), selected: type.value == t, onSelected: (v) => type.value = v ? t : null),
            ]),
          ),
          field(city, 'app.suggest.city'.tr()),
          field(address, 'app.suggest.address'.tr()),
          field(note, 'app.suggest.note'.tr(), lines: 3),
          sh(6),
          Button(
            text: 'app.suggest.submit'.tr(), themeName: UiThemeKeys.buttonPrimary, enabled: name.text.trim().length >= 2 && !busy.value, isLoading: false, showLoader: false,
            onTap: send, height: formatHeight(WsDimens.publishButtonHeight), width: double.infinity,
            decoration: BoxDecoration(color: WsColor.primaryFeed, borderRadius: BorderRadius.circular(r(WsDimens.formRadius))),
            buttonTextStyle: WsText.publishButton,
          ),
        ]),
      ),
    );
  }
}
