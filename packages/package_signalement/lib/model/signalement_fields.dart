import 'package:flutter/material.dart';

/// {@category Model}
/// 
/// Permet de stocker les champs de selection.
class FieldModel<T> {
  /// Nom du champ de selection
  final String? fieldName;

  /// Texte d'attente de choix
  final String? fieldHint;

  final FormFieldValidator<T>? validator;

  /// Liste des possibilités à choisir
  /// [FieldItemModel]
  final List<FieldItemModel<T>> items;

  const FieldModel({
    this.fieldHint,
    this.fieldName,
    this.validator,
    required this.items,
  });
}

/// {@category Model}
/// 
/// Information des items de selection.
/// Si vous fournissez un [childField] et que l'item est sélectionné,
/// alors le [childField] sera affiché.
class FieldItemModel<T> {
  /// Valeur/id de l'item
  final T value;

  /// Valeur renvoyé/affiché par l'item
  final Widget child;

  /// Item possédant ses propres items ou non
  final FieldModel<T>? childField;

  FieldItemModel({
    required this.child,
    required this.value,
    this.childField,
  });
}
