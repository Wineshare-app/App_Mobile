import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

class ProfileFormData {
  String firstname;
  String lastname;
  String? pseudo;
  DateTime? birthdate;
  String? city;
  String? bio;
  ProfileFormData({this.firstname = '', this.lastname = '', this.pseudo, this.birthdate, this.city, this.bio});
}

class ProfileFormLabels {
  final String firstname, lastname, pseudo, birthdate, city, bio, ageError, pseudoError;
  const ProfileFormLabels({required this.firstname, required this.lastname, required this.pseudo, required this.birthdate, required this.city, required this.bio, required this.ageError, required this.pseudoError});
}

/// Formulaire profil (p.3 complétion, p.32 mon compte) : avatar + 6 champs, astérisques rouges, erreur d'âge.
class ProfileForm extends StatefulWidget {
  final ProfileFormData? initial;
  final ProfileFormLabels labels;
  final String? avatarUrl;
  final VoidCallback? onPickAvatar;
  final String? externalPseudoError; // ex. « pseudo déjà pris », renvoyé par l'enregistrement
  final void Function(ProfileFormData data, bool valid) onChanged;
  const ProfileForm({super.key, this.initial, required this.labels, this.avatarUrl, this.onPickAvatar, this.externalPseudoError, required this.onChanged});

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final ProfileFormData _data = widget.initial ?? ProfileFormData();
  late final _firstname = TextEditingController(text: _data.firstname);
  late final _lastname = TextEditingController(text: _data.lastname);
  late final _pseudo = TextEditingController(text: _data.pseudo);
  late final _city = TextEditingController(text: _data.city);
  late final _bio = TextEditingController(text: _data.bio);

  bool get _ageOk => _data.birthdate != null && isAtLeast18(_data.birthdate!);
  bool get _pseudoOk => _data.pseudo != null && isValidPseudo(_data.pseudo!);
  bool get _valid => _data.firstname.trim().isNotEmpty && _data.lastname.trim().isNotEmpty && _pseudoOk && _ageOk && (_data.city?.trim().isNotEmpty ?? false);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _emit());
  }

  void _emit() => widget.onChanged(_data, _valid);

  @override
  void dispose() {
    for (final c in [_firstname, _lastname, _pseudo, _city, _bio]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.labels;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPickAvatar,
          child: Stack(children: [
            CircleAvatar(
              radius: formatWidth(WsDimens.avatarProfile / 2),
              backgroundColor: WsColor.surfaceMuted,
              backgroundImage: widget.avatarUrl != null ? NetworkImage(widget.avatarUrl!) : null,
              child: widget.avatarUrl == null ? Icon(WsGlyphs.user, color: WsColor.textSecondary, size: formatWidth(40)) : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: InkWell(
                onTap: widget.onPickAvatar,
                child: Container(
                  width: formatWidth(30),
                  height: formatWidth(30),
                  decoration: const BoxDecoration(color: WsColor.primary, shape: BoxShape.circle),
                  child: Icon(WsGlyphs.camera, color: WsColor.white, size: formatWidth(16)),
                ),
              ),
            ),
          ]),
        ),
      ),
      sh(24),
      WsFieldLabel(text: l.firstname, required: true),
      FormClassicField(
        key: const Key('profile_firstname'),
        textCapitalization: TextCapitalization.words,
        controller: _firstname,
        isRequired: false,
        hintText: 'Anna',
        onChanged: (v) {
          _data.firstname = v;
          _emit();
        },
      ),
      sh(16),
      WsFieldLabel(text: l.lastname, required: true),
      FormClassicField(
        key: const Key('profile_lastname'),
        textCapitalization: TextCapitalization.words,
        controller: _lastname,
        isRequired: false,
        hintText: 'Clark',
        onChanged: (v) {
          _data.lastname = v;
          _emit();
        },
      ),
      sh(16),
      WsFieldLabel(text: l.pseudo, required: true),
      FormClassicField(
        key: const Key('profile_pseudo'),
        controller: _pseudo,
        isRequired: false,
        hintText: '@anna_wine',
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9._]')), LengthLimitingTextInputFormatter(20)],
        onChanged: (v) {
          setState(() => _data.pseudo = v.isEmpty ? null : v);
          _emit();
        },
      ),
      if (widget.externalPseudoError != null || (_data.pseudo != null && !_pseudoOk)) ...[
        sh(6),
        Row(children: [
          Icon(WsGlyphs.infoCircle, color: WsColor.danger, size: formatWidth(14)),
          sw(6),
          Expanded(child: Text(widget.externalPseudoError ?? l.pseudoError, style: WsText.regular(12, color: WsColor.danger))),
        ]),
      ],
      sh(16),
      WsFieldLabel(text: l.birthdate, required: true),
      FormDateField(
        key: const Key('profile_birthdate'),
        initialValue: _data.birthdate,
        format: DateFormat('dd / MM / yyyy'),
        hintText: 'JJ / MM / AAAA',
        firstDate: DateTime(1900),
        lastDate: DateTime.now(),
        inputDecoration: wsInputDecoration.copyWith(prefixIcon: Icon(WsGlyphs.calendar, color: WsColor.textSecondary, size: formatWidth(18))),
        onChanged: (d) {
          setState(() => _data.birthdate = d);
          _emit();
        },
      ),
      if (_data.birthdate != null && !_ageOk) ...[
        sh(6),
        Row(children: [
          Icon(WsGlyphs.infoCircle, color: WsColor.danger, size: formatWidth(14)),
          sw(6),
          Expanded(child: Text(l.ageError, style: WsText.regular(12, color: WsColor.danger))),
        ]),
      ],
      sh(16),
      WsFieldLabel(text: l.city, required: true),
      FormClassicField(
        key: const Key('profile_city'),
        textCapitalization: TextCapitalization.words,
        controller: _city,
        isRequired: false,
        hintText: 'Paris, France',
        inputDecoration: wsInputDecoration.copyWith(prefixIcon: Icon(WsGlyphs.location, color: WsColor.textSecondary, size: formatWidth(18))),
        onChanged: (v) {
          _data.city = v;
          _emit();
        },
      ),
      sh(16),
      WsFieldLabel(text: l.bio),
      FormTextAreaField(
        controller: _bio,
        textCapitalization: TextCapitalization.sentences,
        isRequired: false,
        minLines: 3,
        maxLines: 5,
        maxLength: 300,
        hintText: 'Parlez de vos goûts en quelques mots simples…',
        fieldName: null,
        onChanged: (v) {
          _data.bio = v.isEmpty ? null : v;
          _emit();
        },
      ),
    ]);
  }
}
