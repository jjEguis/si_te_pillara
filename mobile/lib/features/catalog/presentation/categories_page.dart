import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
import '../../../shared/widgets/sliding_segments.dart';
import '../domain/catalog.dart';
import 'category_card.dart';

class CategoriesPage extends StatefulWidget {
  const CategoriesPage({
    required this.repository,
    required this.onBack,
    required this.onPlay,
    super.key,
  });

  final CatalogRepository repository;
  final VoidCallback onBack;
  final ValueChanged<CategoryId> onPlay;

  @override
  State<CategoriesPage> createState() => _CategoriesPageState();
}

class _CategoriesPageState extends State<CategoriesPage> {
  late Future<List<GameCategory>> _categories = widget.repository
      .loadCategories();
  CategoryFilter _filter = CategoryFilter.all;
  bool _previewOpen = false;

  @override
  Widget build(BuildContext context) {
    final inset = PillaraTokens.of(context).pageInset;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: ListView(
          padding: EdgeInsets.fromLTRB(inset, 48, inset, 18),
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'Volver a Inicio',
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(48),
                      visualDensity: VisualDensity.standard,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 48),
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Categorías',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.displaySmall
                          ?.copyWith(fontSize: 36),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 13),
            SlidingSegments<CategoryFilter>(
              options: [
                for (final filter in CategoryFilter.values)
                  (value: filter, label: filter.label),
              ],
              selected: _filter,
              onSelect: (filter) => setState(() => _filter = filter),
              gradient: PillaraTokens.action,
            ),
            const SizedBox(height: 21),
            FutureBuilder<List<GameCategory>>(
              future: _categories,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: TextButton(
                      onPressed: () {
                        final categories = widget.repository.loadCategories();
                        setState(() {
                          _categories = categories;
                        });
                      },
                      child: const Text(
                        'No pudimos cargar el catálogo. Reintentar',
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: 'Cargando categorías',
                    ),
                  );
                }
                final categories = snapshot.data!
                    .where(
                      (category) =>
                          _filter == CategoryFilter.all ||
                          category.filters.contains(_filter),
                    )
                    .toList();
                if (categories.isEmpty) {
                  return const Text(
                    'Todavía no hay categorías para este filtro.',
                  );
                }
                return Column(
                  children: [
                    for (final category in categories)
                      Padding(
                        key: ValueKey(category.id),
                        padding: const EdgeInsets.only(bottom: 11),
                        child: CategoryCard(
                          category: category,
                          onTap: () => _showPreview(context, category),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showPreview(BuildContext context, GameCategory category) async {
    if (_previewOpen) return;
    _previewOpen = true;
    try {
      final questions = widget.repository.loadQuestions(category.id);
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: PillaraTokens.surface,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : const AnimationStyle(
                duration: PillaraTokens.navigationMotion,
                reverseDuration: PillaraTokens.navigationMotion,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              ),
        builder: (context) => _CategoryPreview(
          category: category,
          questions: questions,
          onPlay: () {
            Navigator.of(context).pop();
            widget.onPlay(category.id);
          },
        ),
      );
    } finally {
      _previewOpen = false;
    }
  }
}

class _CategoryPreview extends StatelessWidget {
  const _CategoryPreview({
    required this.category,
    required this.questions,
    required this.onPlay,
  });

  final GameCategory category;
  final Future<List<CatalogQuestion>> questions;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(category.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          const Text('Preguntas de ejemplo'),
          const SizedBox(height: 16),
          FutureBuilder<List<CatalogQuestion>>(
            future: questions,
            builder: (context, snapshot) {
              if (snapshot.hasError ||
                  (snapshot.hasData && snapshot.data!.isEmpty)) {
                return const Text(
                  'Las preguntas de ejemplo no están disponibles.',
                );
              }
              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Cargando preguntas',
                  ),
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final question in snapshot.data!.take(2))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GlassCard(
                        radius: 16,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                question is OpenQuestion
                                    ? 'Abierta'
                                    : 'Selección múltiple',
                                style: Theme.of(context).textTheme.labelMedium
                                    ?.copyWith(color: PillaraTokens.pink),
                              ),
                              Text(question.prompt),
                              if (question case MultipleChoiceQuestion(
                                :final options,
                              ))
                                for (final option in options)
                                  Text('• ${option.label}'),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          PillButton(
            label: 'Jugar esta categoría',
            primary: true,
            onPressed: onPlay,
          ),
          const SizedBox(height: 8),
          PillButton(
            label: 'Cerrar',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    ),
  );
}
