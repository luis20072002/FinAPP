import 'package:flutter/material.dart';

import '../../core/app_icons.dart';
import '../../data/database.dart';

/// Círculo con el ícono y color de una categoría.
class CategoryAvatar extends StatelessWidget {
  final CategoryRow? category;
  final double size;

  const CategoryAvatar({super.key, required this.category, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final color = category == null
        ? Theme.of(context).colorScheme.outline
        : Color(category!.color);
    final icon = category == null ? Icons.category : iconForKey(category!.icon);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}
