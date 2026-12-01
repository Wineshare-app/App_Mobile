import 'package:flutter/material.dart';
import 'package:giphy_get/giphy_get.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';

/// Configuration pour le picker de GIFs
class GifPickerConfig {
  /// Clé API Giphy (obligatoire pour utiliser le service)
  final String giphyApiKey;

  /// Langue pour les résultats de recherche
  final String language;

  /// Nombre de GIFs par page
  final int pageSize;

  /// Rating des GIFs (g, pg, pg-13, r)
  final String rating;

  /// Activer/désactiver les GIFs
  final bool enableGifs;

  const GifPickerConfig({
    required this.giphyApiKey,
    this.language = 'fr',
    this.pageSize = 20,
    this.rating = 'g',
    this.enableGifs = true,
  });
}

/// Widget pour afficher et sélectionner des GIFs
class GifPickerSheet extends StatefulWidget {
  final String apiKey;
  final Function(GiphyGif) onGifSelected;
  final String? searchHint;
  final Color? backgroundColor;
  final Color? searchBarColor;

  const GifPickerSheet({
    super.key,
    required this.apiKey,
    required this.onGifSelected,
    this.searchHint,
    this.backgroundColor,
    this.searchBarColor,
  });

  /// Affiche le picker de GIFs en modal bottom sheet
  static Future<GiphyGif?> show(
    BuildContext context, {
    required String apiKey,
    String? searchHint,
    Color? backgroundColor,
  }) async {
    return showModalBottomSheet<GiphyGif>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: GifPickerSheet(
            apiKey: apiKey,
            searchHint: searchHint,
            backgroundColor: backgroundColor,
            onGifSelected: (gif) => Navigator.pop(context, gif),
          ),
        ),
      ),
    );
  }

  @override
  State<GifPickerSheet> createState() => _GifPickerSheetState();
}

class _GifPickerSheetState extends State<GifPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<GiphyGif> _gifs = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _offset = 0;
  String _currentQuery = '';
  GiphyClient? _client;

  @override
  void initState() {
    super.initState();
    _client = GiphyClient(apiKey: widget.apiKey, randomId: '');
    _loadTrendingGifs();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMoreGifs();
    }
  }

  Future<void> _loadTrendingGifs() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _gifs = [];
      _offset = 0;
      _hasMore = true;
      _currentQuery = '';
    });

    try {
      final collection = await _client!.trending(
        offset: 0,
        limit: 20,
        rating: GiphyRating.g,
      );

      setState(() {
        _gifs = collection.data;
        _isLoading = false;
        _hasMore = (_gifs.length) >= 20;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      printExcept('Error loading trending GIFs: $e');
    }
  }

  Future<void> _searchGifs(String query) async {
    if (_isLoading || query.isEmpty) {
      if (query.isEmpty) _loadTrendingGifs();
      return;
    }

    setState(() {
      _isLoading = true;
      _gifs = [];
      _offset = 0;
      _hasMore = true;
      _currentQuery = query;
    });

    try {
      final collection = await _client!.search(
        query,
        offset: 0,
        limit: 20,
        rating: GiphyRating.g,
        lang: GiphyLanguage.french,
      );

      setState(() {
        _gifs = collection.data;
        _isLoading = false;
        _hasMore = (_gifs.length) >= 20;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      printExcept('Error searching GIFs: $e');
    }
  }

  Future<void> _loadMoreGifs() async {
    if (_isLoading || !_hasMore) return;

    setState(() => _isLoading = true);
    _offset += 20;

    try {
      GiphyCollection collection;

      if (_currentQuery.isEmpty) {
        collection = await _client!.trending(
          offset: _offset,
          limit: 20,
          rating: GiphyRating.g,
        );
      } else {
        collection = await _client!.search(
          _currentQuery,
          offset: _offset,
          limit: 20,
          rating: GiphyRating.g,
          lang: GiphyLanguage.french,
        );
      }

      final newGifs = collection.data;

      setState(() {
        _gifs.addAll(newGifs);
        _isLoading = false;
        _hasMore = newGifs.length >= 20;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      printExcept('Error loading more GIFs: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Handle
        Container(
          margin: const EdgeInsets.symmetric(vertical: 12),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        // Search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: FormClassicField(
            isRequired: false,
            controller: _searchController,
            hintText: widget.searchHint ?? 'Rechercher un GIF...',
            onChanged: (value) {
              setState(() {});
            },
            onSubmitted: _searchGifs,
            textInputAction: TextInputAction.search,
          ),
        ),
        // Trending label
        if (_currentQuery.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.local_fire_department,
                    color: Colors.orange, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Tendances',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        // GIF grid
        Expanded(
          child: _isLoading && _gifs.isEmpty
              ? const Center(child: CircularProgressIndicator())
              : _gifs.isEmpty
                  ? Center(
                      child: Text(
                        'Aucun GIF trouvé',
                        style: TextStyle(color: Colors.grey[600]),
                      ),
                    )
                  : GridView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(8),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                        childAspectRatio: 1,
                      ),
                      itemCount: _gifs.length + (_hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index >= _gifs.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(16),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final gif = _gifs[index];
                        final previewUrl = gif.images?.fixedWidth?.url ??
                            gif.images?.original?.url ??
                            '';

                        return GestureDetector(
                          onTap: () => widget.onGifSelected(gif),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              color: Colors.grey[300],
                              child: previewUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: previewUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) => Container(
                                        color: Colors.grey[300],
                                        child: const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                      errorWidget: (context, url, error) =>
                                          const Icon(Icons.error),
                                    )
                                  : const Icon(Icons.gif),
                            ),
                          ),
                        );
                      },
                    ),
        ),
        // Powered by Giphy
        Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).padding.bottom + 8,
            top: 8,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Powered by ',
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
              Image.network(
                'https://giphy.com/static/img/giphy_logo_square_social.png',
                height: 20,
                errorBuilder: (_, __, ___) => const Text('GIPHY'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
