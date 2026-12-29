import 'package:material_ui/material_ui.dart';

/// Maps persisted icon keys to Material [IconData] so Drift stores stable
/// string keys rather than fragile code points.
abstract final class CategoryPalette {
  static const Map<String, IconData> icons = {
    'restaurant': Icons.restaurant_rounded,
    'directions_car': Icons.directions_car_rounded,
    'home': Icons.home_rounded,
    'shopping_bag': Icons.shopping_bag_rounded,
    'bolt': Icons.bolt_rounded,
    'favorite': Icons.favorite_rounded,
    'movie': Icons.movie_rounded,
    'flight': Icons.flight_rounded,
    'school': Icons.school_rounded,
    'payments': Icons.payments_rounded,
    'savings': Icons.savings_rounded,
    'category': Icons.category_rounded,
  };

  static IconData iconFor(String key) => icons[key] ?? Icons.category_rounded;

  static Color colorFromHex(int argb) => Color(argb);
}
