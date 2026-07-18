import 'package:flutter/material.dart';

/// Catálogo fijo de íconos disponibles para categorías.
///
/// En la base de datos se guarda solo la llave (`String`), no el codePoint:
/// así el *tree shaking* de íconos sigue funcionando y el esquema queda liviano.
const Map<String, IconData> categoryIconOptions = {
  'restaurant': Icons.restaurant,
  'cart': Icons.shopping_cart,
  'coffee': Icons.local_cafe,
  'bus': Icons.directions_bus,
  'car': Icons.directions_car,
  'fuel': Icons.local_gas_station,
  'bolt': Icons.bolt,
  'water': Icons.water_drop,
  'wifi': Icons.wifi,
  'phone': Icons.smartphone,
  'home': Icons.home,
  'game': Icons.sports_esports,
  'movie': Icons.movie,
  'music': Icons.music_note,
  'health': Icons.medical_services,
  'fitness': Icons.fitness_center,
  'school': Icons.school,
  'subs': Icons.subscriptions,
  'pet': Icons.pets,
  'clothes': Icons.checkroom,
  'gift': Icons.card_giftcard,
  'travel': Icons.flight,
  'party': Icons.celebration,
  'tools': Icons.build,
  'work': Icons.work,
  'laptop': Icons.laptop_mac,
  'cash': Icons.attach_money,
  'savings': Icons.savings,
  'chart': Icons.trending_up,
  'category': Icons.category,
};

/// Ícono para una llave guardada en BD (con respaldo si la llave no existe).
IconData iconForKey(String key) => categoryIconOptions[key] ?? Icons.category;

/// Paleta de colores disponibles para categorías (se guarda el ARGB como int).
const List<Color> categoryColorOptions = [
  Color(0xFFEF6C57), // coral
  Color(0xFFF2A33C), // naranja
  Color(0xFFF7CE45), // amarillo
  Color(0xFF7BC96F), // verde claro
  Color(0xFF2EBD85), // esmeralda
  Color(0xFF4DB6AC), // teal
  Color(0xFF4FA3E3), // azul
  Color(0xFF7986CB), // índigo
  Color(0xFFB07CE8), // violeta
  Color(0xFFE57BB1), // rosa
  Color(0xFFA1887F), // marrón
  Color(0xFF90A4AE), // gris azulado
];
