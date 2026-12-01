import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Barre de recherche partagée : champ blanc arrondi, loupe, croix
/// d'effacement dès qu'il y a du texte, icône de filtres optionnelle posée sur le fond.
/// Même dessin que la barre des évènements (`_SearchBar`).
/// Consommée telle quelle par Mon réseau : toute évolution de signature passe par Explorer.
class WsSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  /// `null` = pas d'icône de filtres.
  final VoidCallback? onFilters;

  const WsSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.focusNode,
    this.onFilters,
  });

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Container(
            height: formatHeight(WsDimens.searchField),
            padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.searchIconPadding)),
            decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.searchFieldRadius))),
            child: Row(children: [
              Icon(WsGlyphs.search, size: formatWidth(WsDimens.searchIcon), color: WsColor.navy50),
              sw(WsDimens.searchTextGap),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style: WsText.searchValue,
                  textInputAction: TextInputAction.search,
                  onChanged: onChanged,
                  onSubmitted: onSubmitted,
                  decoration: InputDecoration(
                    isDense: true,
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: WsText.searchHint,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
              // Écoute le controller : la croix suit aussi un texte posé par le code.
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          controller.clear();
                          onChanged?.call('');
                        },
                        child: Padding(
                          padding: EdgeInsets.only(left: formatWidth(8)),
                          child: Container(
                            width: formatWidth(WsDimens.searchClear),
                            height: formatWidth(WsDimens.searchClear),
                            decoration: const BoxDecoration(color: WsColor.navy50, shape: BoxShape.circle),
                            child: Icon(WsGlyphs.close, size: formatWidth(10), color: WsColor.white),
                          ),
                        ),
                      ),
              ),
            ]),
          ),
        ),
        if (onFilters != null) ...[
          sw(WsDimens.searchFilterGap),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onFilters,
            child: Icon(WsGlyphs.setting4, size: formatWidth(WsDimens.searchFilterButton), color: WsColor.primaryFeed),
          ),
        ],
      ]);
}
