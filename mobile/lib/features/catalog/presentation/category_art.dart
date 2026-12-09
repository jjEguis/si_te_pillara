import 'package:material_ui/material_ui.dart';

import '../domain/catalog.dart';

/// Recursos Romantic Chrome de cada categoría.
extension CategoryArt on CategoryId {
  String get artAsset => switch (this) {
    CategoryId.history => 'assets/categories/nuestra_historia.png',
    CategoryId.knowledge => 'assets/categories/cuanto_me_conoces.png',
    CategoryId.trick => 'assets/categories/preguntas_trampa.png',
    CategoryId.future => 'assets/categories/nuestro_futuro.png',
    CategoryId.unfiltered => 'assets/categories/sin_filtros.png',
    CategoryId.connection => 'assets/categories/conexion_profunda.png',
  };
}

/// Icono 3D de la categoría. El título siempre acompaña al recurso, así que la
/// imagen queda fuera del árbol semántico para no duplicarlo.
class CategoryEmblem extends StatelessWidget {
  const CategoryEmblem({required this.category, this.size = 72, super.key});

  final CategoryId category;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    category.artAsset,
    width: size,
    height: size,
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
