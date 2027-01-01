/// Fractional indexing helper for O(1) drag-and-drop reordering in Kanban/Lists.
class FractionalIndex {
  static double between(double? prev, double? next) {
    if (prev == null && next == null) return 1000.0;
    if (prev == null) return next! - 1000.0;
    if (next == null) return prev + 1000.0;
    return (prev + next) / 2.0;
  }
}
