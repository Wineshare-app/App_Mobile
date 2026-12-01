import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';

/// Barre « Rechercher… » de la messagerie, sur le motif de la recherche des évènements du client
/// (`events_page.dart`) : mêmes jetons, même croix d'effacement.
class ProSearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const ProSearchField({super.key, required this.hint, required this.onChanged});

  @override
  State<ProSearchField> createState() => _ProSearchFieldState();
}

class _ProSearchFieldState extends State<ProSearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _changed(String value) {
    widget.onChanged(value);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Container(
        height: formatHeight(WsDimens.searchField),
        padding: EdgeInsets.symmetric(horizontal: formatWidth(WsDimens.searchIconPadding)),
        decoration: BoxDecoration(color: WsColor.surface, borderRadius: BorderRadius.circular(r(WsDimens.searchFieldRadius))),
        child: Row(children: [
          Icon(WsGlyphs.search, size: formatWidth(WsDimens.searchIcon), color: WsColor.navy50),
          sw(WsDimens.searchTextGap),
          Expanded(
            child: TextField(
              controller: _controller,
              style: WsText.searchValue,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: WsText.searchHint,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (_controller.text.isNotEmpty)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                _controller.clear();
                _changed('');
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
        ]),
      );
}
