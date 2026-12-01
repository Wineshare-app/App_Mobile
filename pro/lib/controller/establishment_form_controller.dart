import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';

import '../provider/establishment_provider.dart';
import '../repository/address_locator.dart';
import '../repository/address_suggester.dart';
import '../util/opening_hours.dart';
import '../util/quota.dart';

/// Valeurs du champ `type` (le seed stocke « bar » / « caviste », le segmenté de p-093 en donne
/// les libellés). Écrites telles quelles : le client filtre l'explorateur p-041 dessus.
const String kEstTypeBar = 'bar';
const String kEstTypeCaviste = 'caviste';

/// Brouillon de la fiche établissement (p-093). Une seule écriture Firestore par session
/// d'édition : rien ne part avant le tap sur « Enregistrer ».
@immutable
class EstablishmentFormState {
  /// `null` = la fiche n'existe pas encore (le professionnel vient de s'inscrire).
  final String? id;
  final String type, name, description, address;

  /// Facultatifs : ce que le bouton « Contacter » de la fiche client propose (mail, téléphone).
  final String contactEmail, contactPhone;
  final List<String> tags;

  /// URLs **déjà en ligne**. Restent des String de bout en bout : un élément d'un autre type
  /// fait lever le cast à la relecture, donc rend `null` à `fetchById` et retire silencieusement
  /// le document de `fetchAll` — l'établissement disparaîtrait du sélecteur de publication.
  final List<String> images;
  final String? logoUrl;

  /// Toggle « Établissement visible » de p-094. Règle métier : une fiche incomplète repasse à
  /// `false` quoi qu'en dise le toggle.
  final bool visible;

  /// `mon..sun` bruts, tels qu'ils partent en base. Jamais castés : la lecture passe par
  /// `OpeningHours.rangeOf`, qui tolère un jour absent ou une valeur inattendue.
  final Map<String, dynamic> openingHours;

  /// Choisies dans le sélecteur, envoyées au Storage **seulement** à l'enregistrement : rien
  /// n'est uploadé pour une saisie abandonnée.
  final List<File> newPhotos;
  final File? newLogo;

  /// `false` tant que la fiche chargée n'a pas été posée : l'état par défaut d'un contrôleur
  /// tout juste construit ne doit pas être pris pour une fiche vide.
  final bool hydrated;
  final bool dirty, saving;
  final Object? error;

  /// Levé par un enregistrement qui a écrit l'adresse sans pouvoir la localiser : la fiche est enregistrée, mais sans
  /// position (celle qui existait est conservée). L'écran en tire un message non bloquant ; le prochain `save` le rebaisse.
  final bool addressNotLocated;

  /// La suggestion d'adresse choisie dans la liste. Elle ne sert à l'enregistrement que tant que le champ porte encore son
  /// libellé : modifier le texte l'invalide sans qu'il faille la retirer ici.
  final AddressSuggestion? picked;

  const EstablishmentFormState({
    this.id,
    this.type = '',
    this.name = '',
    this.description = '',
    this.address = '',
    this.contactEmail = '',
    this.contactPhone = '',
    this.tags = const [],
    this.images = const [],
    this.logoUrl,
    this.visible = false,
    this.openingHours = const {},
    this.newPhotos = const [],
    this.newLogo,
    this.hydrated = false,
    this.dirty = false,
    this.saving = false,
    this.error,
    this.addressNotLocated = false,
    this.picked,
  });

  EstablishmentFormState copyWith({
    String? id,
    String? type,
    String? name,
    String? description,
    String? address,
    String? contactEmail,
    String? contactPhone,
    List<String>? tags,
    List<String>? images,
    String? logoUrl,
    bool clearLogoUrl = false,
    bool? visible,
    Map<String, dynamic>? openingHours,
    List<File>? newPhotos,
    File? newLogo,
    bool clearNewLogo = false,
    bool? hydrated,
    bool? dirty,
    bool? saving,
    Object? error,
    bool clearError = false,
    bool? addressNotLocated,
    AddressSuggestion? picked,
    bool clearPicked = false,
  }) =>
      EstablishmentFormState(
        id: id ?? this.id,
        type: type ?? this.type,
        name: name ?? this.name,
        description: description ?? this.description,
        address: address ?? this.address,
        contactEmail: contactEmail ?? this.contactEmail,
        contactPhone: contactPhone ?? this.contactPhone,
        tags: tags ?? this.tags,
        images: images ?? this.images,
        logoUrl: clearLogoUrl ? null : (logoUrl ?? this.logoUrl),
        visible: visible ?? this.visible,
        openingHours: openingHours ?? this.openingHours,
        newPhotos: newPhotos ?? this.newPhotos,
        newLogo: clearNewLogo ? null : (newLogo ?? this.newLogo),
        hydrated: hydrated ?? this.hydrated,
        dirty: dirty ?? this.dirty,
        saving: saving ?? this.saving,
        error: clearError ? null : (error ?? this.error),
        addressNotLocated: addressNotLocated ?? this.addressNotLocated,
        picked: clearPicked ? null : (picked ?? this.picked),
      );

  /// Valeurs de départ d'un brouillon : la fiche chargée, ou rien si elle n'existe pas encore.
  /// Pure — le formulaire s'en sert pour semer ses champs texte sans toucher au provider.
  factory EstablishmentFormState.from(EstablishmentModel? e) => EstablishmentFormState(
        id: e?.id,
        type: e?.type ?? '',
        name: e?.name ?? '',
        description: e?.description ?? '',
        // Le champ édite `address` SEUL : `city`, `postalCode` et `region` ne se saisissent pas,
        // `save` les écrit d'après le géocodage de l'adresse, et les concaténer ici les
        // réécrirait en double dans `address`.
        address: e?.address ?? '',
        contactEmail: e?.contactEmail ?? '',
        contactPhone: e?.contactPhone ?? '',
        tags: e?.tags ?? const [],
        images: e?.images ?? const [],
        logoUrl: e?.logoUrl,
        // Une fiche neuve part visible (p-105 : interrupteur allumé) ; `diff` la publie seulement si elle est valide.
        visible: e?.visible ?? true,
        openingHours: e?.openingHours ?? const {},
        hydrated: true,
      );

  /// Les 5 champs à astérisque de p-093. Photos et logo n'en portent pas.
  /// `type` vaut « bar » ou « caviste » ; un document legacy sans type est invalide tant que le
  /// professionnel n'a pas touché le segmenté — le segmenté affiche alors « Bar à vin » sans le
  /// stocker, ce qui est le seul choix honnête tant qu'on n'invente pas sa valeur à sa place.
  ///
  /// Les tags ne sont exigés que d'un compte [premium] : un compte gratuit ne peut pas en poser, et sa fiche
  /// resterait sinon invalide, donc invisible (voir `diff`), pour toujours.
  bool isValid({required bool premium}) =>
      type.isNotEmpty &&
      name.trim().isNotEmpty &&
      description.trim().isNotEmpty &&
      address.trim().isNotEmpty &&
      (!premium || tags.isNotEmpty);

  /// Vides permis. Un contact mal formé ne part pas en base : `save` refuse, le formulaire dit pourquoi.
  bool get contactEmailValid => contactEmail.trim().isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(contactEmail.trim());
  bool get contactPhoneValid => contactPhone.trim().isEmpty || RegExp(r'^\+?[0-9 .()\-]{6,20}$').hasMatch(contactPhone.trim());
  bool get contactValid => contactEmailValid && contactPhoneValid;

  /// Index du segmenté « Bar à vin | Caviste ».
  int get typeIndex => type == kEstTypeCaviste ? 1 : 0;
}

/// Comparaison de deux tables d'horaires. Leurs valeurs sont elles-mêmes des `Map`, que
/// `mapEquals` ne compare que par référence : rouvrir la feuille d'un jour sans rien y changer
/// rendrait le formulaire sale. La forme canonique tranche aussi `close: 0` ≡ `close: 1440`.
String _canon(Map<String, dynamic> hours) => jsonEncode(OpeningHours.normalize(hours));

/// Édition de la fiche (Tasks P3/P5/P7). Toute écriture passe par `updateFields` : `toJson()`
/// émettrait `partner: false`, `rating: 0`, `reviewsCount: 0` et remettrait les agrégats à zéro
/// même en `merge: true`, alors que ces agrégats sont calculés par le serveur (`onWritePostRating`) à partir des publications.
class EstablishmentFormController extends StateNotifier<EstablishmentFormState> {
  final EstablishmentRepository repo;
  final MediaStorage storage;

  /// Localise l'adresse à l'enregistrement (création, ou adresse modifiée).
  final AddressLocator locator;

  /// Pour la photo de profil (`users/{uid}`) ; `null` = `FirebaseFirestore.instance`, lu seulement à l'écriture.
  final FirebaseFirestore? db;

  /// Le compte est-il abonné ? Lue à l'enregistrement, pas à la construction : l'abonnement peut changer pendant
  /// la saisie. Par défaut `true`, la règle historique ; le provider passe `isPremiumProvider`.
  final bool Function() isPremium;

  /// Valeurs chargées : la référence du diff et de `dirty`.
  EstablishmentFormState _initial = const EstablishmentFormState();
  String? _hydratedId;
  bool _hydrated = false;

  EstablishmentFormController({required this.repo, required this.storage, required this.locator, this.db, this.isPremium = _premiumByDefault}) : super(const EstablishmentFormState());

  static bool _premiumByDefault() => true;

  /// Charge la fiche une seule fois. Rejouée à chaque remontage de l'écran (changement de
  /// sous-onglet, rafraîchissement du provider) : sans cette garde, elle écraserait la saisie.
  /// À appeler HORS d'un cycle de vie de widget — Riverpod interdit d'y modifier un provider.
  void hydrate(EstablishmentModel? e) {
    if (_hydrated && _hydratedId == e?.id) return;
    _hydrated = true;
    _hydratedId = e?.id;
    _initial = EstablishmentFormState.from(e);
    state = _initial;
  }

  void setType(String v) => _apply(state.copyWith(type: v));
  void setName(String v) => _apply(state.copyWith(name: v));
  void setDescription(String v) => _apply(state.copyWith(description: v));
  void setAddress(String v) => _apply(state.copyWith(address: v));
  void setContactEmail(String v) => _apply(state.copyWith(contactEmail: v));
  void setContactPhone(String v) => _apply(state.copyWith(contactPhone: v));

  /// Le professionnel a choisi une suggestion : son libellé devient l'adresse, et sa position, sa commune, son code postal
  /// et sa région partent à l'enregistrement sans géocodage (voir [_pickedLocation]).
  void selectSuggestion(AddressSuggestion s) => _apply(state.copyWith(address: s.label, picked: s));

  /// Le catalogue est figé (`kEstablishmentTags`) et plafonné : la feuille refuse au-delà, on
  /// tronque ici aussi pour qu'aucun appelant ne puisse en écrire 5.
  void setTags(List<String> v) => _apply(state.copyWith(tags: v.take(kMaxEstablishmentTags).toList()));

  void setVisible(bool v) => _apply(state.copyWith(visible: v));

  /// Un jour entier remplacé par la feuille (`{closed: true}` ou `{closed: false, open, close}`).
  void setDay(String key, Map<String, dynamic> day) => _apply(state.copyWith(openingHours: {...state.openingHours, key: day}));

  /// Un compte gratuit n'a que [kFreeGalleryPhotos] photo dans la galerie, celles déjà en ligne comprises ; un abonné n'a
  /// pas de limite. L'abonnement est relu à chaque appel.
  bool get canAddPhoto => isPremium() || state.images.length + state.newPhotos.length < kFreeGalleryPhotos;

  /// Sans effet quand la galerie est pleine (voir [canAddPhoto]) : l'écran ouvre alors la modale « Abonnement requis ».
  void addPhoto(File f) {
    if (canAddPhoto) _apply(state.copyWith(newPhotos: [...state.newPhotos, f]));
  }
  void removeNewPhoto(File f) => _apply(state.copyWith(newPhotos: state.newPhotos.where((x) => x.path != f.path).toList()));

  /// Retire l'URL de la fiche. L'objet reste dans le Storage : `MediaStorage` ne sait supprimer
  /// que par chemin, et une URL de téléchargement ne s'y remonte pas. Dette assumée, signalée.
  void removeImage(String url) => _apply(state.copyWith(images: state.images.where((u) => u != url).toList()));

  void setLogo(File f) => _apply(state.copyWith(newLogo: f));

  /// Abandon confirmé (modale p-095) : on revient aux valeurs chargées.
  void reset() => state = _initial;

  void _apply(EstablishmentFormState next) => state = next.copyWith(dirty: _isDirty(next));

  /// La condition qui fait entrer `address` dans le `diff` ; sert aussi à décider de localiser. Une fiche à créer
  /// part d'une adresse vide : toute adresse saisie y est donc « modifiée ». Les deux côtés sont rognés : après la
  /// création, `_initial` porte l'adresse saisie telle quelle, et ne doit pas la faire repasser pour modifiée.
  bool get _addressChanged => state.address.trim() != _initial.address.trim();

  bool _isDirty(EstablishmentFormState s) =>
      s.type != _initial.type ||
      s.name != _initial.name ||
      s.description != _initial.description ||
      s.address != _initial.address ||
      s.contactEmail != _initial.contactEmail ||
      s.contactPhone != _initial.contactPhone ||
      !listEquals(s.tags, _initial.tags) ||
      s.visible != _initial.visible ||
      _canon(s.openingHours) != _canon(_initial.openingHours) ||
      !listEquals(s.images, _initial.images) ||
      s.newPhotos.isNotEmpty ||
      s.newLogo != null;

  /// **Uniquement les champs réellement modifiés.** Un sérialiseur qui émet toutes ses clés
  /// passerait la liste blanche et l'assert sans broncher, puis viderait en base ce que
  /// l'appelant n'a pas renseigné.
  ///
  /// [located] = l'adresse localisée par `save` : sa position est écrite en `location: {lat, lng}` (jamais à plat), et
  /// sa ville, son code postal, sa région, son département et son pays en `city`, `postalCode`, `region`, `department`,
  /// `country`, seulement avec l'`address` qu'elle
  /// localise. Un champ que le géocodeur ne fournit pas (`null` ou vide) n'est pas écrit : jamais de chaîne vide, jamais
  /// d'effacement. Sans [located], aucun de ces champs n'est dans le diff, donc aucun n'est touché. `diff` reste
  /// synchrone et pur : il ne localise rien lui-même.
  Map<String, dynamic> diff({List<String>? images, String? logoUrl, LocatedAddress? located}) {
    final imgs = images ?? state.images;
    final logo = logoUrl ?? state.logoUrl;
    final d = <String, dynamic>{};
    if (state.type != _initial.type) d['type'] = state.type;
    if (state.name.trim() != _initial.name) {
      d['name'] = state.name.trim();
      d['nameNormalized'] = normalize(state.name.trim());
    }
    if (state.description.trim() != _initial.description) d['description'] = state.description.trim();
    if (_addressChanged) {
      d['address'] = state.address.trim();
      if (located != null) {
        d['location'] = {'lat': located.lat, 'lng': located.lng};
        for (final (key, value) in [
          ('city', located.city),
          ('postalCode', located.postalCode),
          ('region', located.region),
          ('department', located.department),
          ('country', located.country),
        ]) {
          if (value != null && value.isNotEmpty) d[key] = value;
        }
      }
    }
    if (state.contactEmail.trim() != _initial.contactEmail.trim()) d['contactEmail'] = state.contactEmail.trim();
    if (state.contactPhone.trim() != _initial.contactPhone.trim()) d['contactPhone'] = state.contactPhone.trim();
    if (!listEquals(state.tags, _initial.tags)) d['tags'] = state.tags;
    // Écrit sous sa forme canonique : minuit vaut 1440, les 7 jours sont présents.
    if (_canon(state.openingHours) != _canon(_initial.openingHours)) d['openingHours'] = OpeningHours.normalize(state.openingHours);
    if (!listEquals(imgs, _initial.images)) d['images'] = imgs;
    if (logo != null && logo != _initial.logoUrl) d['logoUrl'] = logo;
    // Règle métier : une fiche à laquelle il manque un champ obligatoire ne peut pas être
    // publiée, quel que soit l'état du toggle.
    final visible = state.isValid(premium: isPremium()) && state.visible;
    // À la création (`_initial` sans id), toujours écrit : sans lui le document n'aurait pas de `visible` et l'Explorer ne le verrait pas.
    if (visible != _initial.visible || _initial.id == null) d['visible'] = visible;
    return d;
  }

  /// L'adresse localisée, ou `null` (non localisée). Rejoue les bornes sur ce que rend le localisateur : une position
  /// non finie ou hors bornes ne part jamais en base, quelle que soit l'implémentation, ni la commune qui l'accompagne.
  Future<LocatedAddress?> _locate(String address) async {
    final found = await locator.locate(address);
    return found == null || validPosition(found.lat, found.lng) == null ? null : found;
  }

  /// Ce que porte la suggestion choisie, tant que [address] (rognée) est encore son libellé et que sa position passe les
  /// mêmes bornes que ce que rend le localisateur ; sinon `null`, et `save` géocode le texte comme avant.
  LocatedAddress? _pickedLocation(String address) {
    final p = state.picked;
    return p != null && p.label == address && validPosition(p.located.lat, p.located.lng) != null ? p.located : null;
  }

  /// Envois Storage puis **une seule** écriture Firestore. `false` = rien n'a été écrit.
  Future<bool> save({required String ownerUid}) async {
    if (state.saving || !state.contactValid) return false;
    state = state.copyWith(saving: true, clearError: true, addressNotLocated: false);
    // Chemins écrits par CET enregistrement, à purger si l'écriture Firestore n'a pas lieu.
    final uploaded = <String>[];
    try {
      // Avant toute écriture, pour que la position, la ville, le code postal et la région partent dans la même écriture
      // que l'adresse (la création comprise). Un échec n'empêche rien : la fiche est enregistrée sans `location`, `city`,
      // `postalCode` ni `region`, ceux qui existent ne sont jamais touchés.
      final address = state.address.trim();
      final locate = address.isNotEmpty && _addressChanged;
      // Une suggestion choisie porte déjà une position exacte : le géocodeur de la plateforme, qui devine, n'est appelé que sans elle.
      final located = locate ? (_pickedLocation(address) ?? await _locate(address)) : null;
      final notLocated = locate && located == null;

      var id = state.id;
      if (id == null) {
        // La création précède les envois : `create` utilise `add()`, l'id n'existe qu'après
        // l'écriture et le chemin `establishments/{id}/…` est inconnu avant. Seul cas à deux
        // écritures ; il disparaîtra si `commun` expose un `newId()`.
        id = await repo.create(diff(images: const [], located: located), ownerUid: ownerUid);
        _initial = state.copyWith(id: id);
      }

      final images = [...state.images];
      for (final f in state.newPhotos) {
        // `{n}` = horodatage : un compteur sur `images.length` réécrirait une photo existante
        // dès qu'une plus ancienne a été retirée.
        final path = 'establishments/$id/photos/${DateTime.now().microsecondsSinceEpoch}.jpg';
        images.add(await storage.upload(path: path, file: f, contentType: 'image/jpeg'));
        uploaded.add(path);
      }

      var logoUrl = state.logoUrl;
      if (state.newLogo != null) {
        const logoName = 'logo.jpg';
        final path = 'establishments/$id/$logoName';
        logoUrl = await storage.upload(path: path, file: state.newLogo!, contentType: 'image/jpeg');
        // Un logo de remplacement occupe le MÊME chemin : le purger effacerait aussi l'ancien,
        // que la fiche pointerait encore si l'écriture échoue.
        if (state.logoUrl == null) uploaded.add(path);
      }

      if (!mounted) {
        // Écran quitté pendant l'envoi : ne rien écrire, nettoyer le Storage.
        for (final p in uploaded) {
          await storage.delete(p);
        }
        return false;
      }

      final fields = diff(images: images, logoUrl: logoUrl, located: located);
      if (fields.isNotEmpty) await repo.updateFields(id, fields);
      // Après la fiche, et jamais bloquant : un échec ici passerait par la purge, qui effacerait un premier
      // logo que la fiche pointe déjà. Le rattrapage de l'onglet reposera la photo si elle manque.
      if (state.newLogo != null) {
        await setProfileImage(db ?? FirebaseFirestore.instance, uid: ownerUid, url: logoUrl!)
            .catchError((e) => debugPrint('photo de profil pro non synchronisée: $e'));
      }

      _initial = state.copyWith(
        id: id,
        images: images,
        logoUrl: logoUrl,
        newPhotos: const [],
        clearNewLogo: true,
        dirty: false,
        saving: false,
        addressNotLocated: notLocated,
        clearPicked: true, // elle est écrite : une retouche ultérieure du texte repart du géocodage
      );
      if (mounted) state = _initial;
      return true;
    } catch (e) {
      for (final p in uploaded) {
        await storage.delete(p);
      }
      if (mounted) state = state.copyWith(saving: false, error: e);
      return false;
    }
  }
}

/// Non `autoDispose` : l'état doit survivre au changement de SOUS-onglet Informations ↔ Horaires
/// (qui démonte le formulaire) et être lisible par le shell, qui interroge `dirty` avant de
/// changer d'onglet.
final establishmentFormControllerProvider =
    StateNotifierProvider<EstablishmentFormController, EstablishmentFormState>(
  (ref) => EstablishmentFormController(
    repo: ref.watch(establishmentRepositoryProvider),
    storage: ref.watch(mediaStorageProvider),
    locator: ref.watch(addressLocatorProvider),
    // Lu à la demande, pas surveillé : un changement d'abonnement ne doit pas reconstruire le contrôleur et perdre la saisie.
    isPremium: () => ref.read(isPremiumProvider),
  ),
);
