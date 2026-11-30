import 'package:material_ui/material_ui.dart';

import '../../../app/theme/pillara_theme.dart';
import '../../../shared/widgets/design_widgets.dart';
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

  @override
  Widget build(BuildContext context) {
    final inset = PillaraTokens.of(context).pageInset;
    return ListView(
      padding: EdgeInsets.fromLTRB(inset, 73, inset, 18),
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
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: Semantics(
                header: true,
                child: Text(
                  'Categorías',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        _CategoryFilters(
          selected: _filter,
          onSelect: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: 29),
        FutureBuilder<List<GameCategory>>(
          future: _categories,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: TextButton(
                  onPressed: () => setState(
                    () => _categories = widget.repository.loadCategories(),
                  ),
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
              return const Text('Todavía no hay categorías para este filtro.');
            }
            return Column(
              children: [
                for (final category in categories)
                  Padding(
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
    );
  }

  void _showPreview(BuildContext context, GameCategory category) {
    final questions = widget.repository.loadQuestions(category.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: PillaraTokens.surface,
      builder: (context) => _CategoryPreview(
        category: category,
        questions: questions,
        onPlay: () {
          Navigator.of(context).pop();
          widget.onPlay(category.id);
        },
      ),
    );
  }
}

class _CategoryFilters extends StatelessWidget {
  const _CategoryFilters({required this.selected, required this.onSelect});

  final CategoryFilter selected;
  final ValueChanged<CategoryFilter> onSelect;

  @override
  Widget build(BuildContext context) => GlassCard(
    radius: 28,
    child: Row(
      children: [
        for (final filter in CategoryFilter.values)
          Expanded(
            child: Semantics(
              selected: selected == filter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: selected == filter ? PillaraTokens.action : null,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: PillaraTokens.border),
                ),
                child: TextButton(
                  onPressed: () => onSelect(filter),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    visualDensity: VisualDensity.standard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                    foregroundColor: selected == filter
                        ? const Color(0xff25101d)
                        : PillaraTokens.ink,
                    textStyle: const TextStyle(
                      fontSize: 14,
                      fontFamily: 'Manrope',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  child: Text(filter.label, textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
      ],
    ),
  );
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
