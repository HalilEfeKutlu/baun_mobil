class MealMenu {
  const MealMenu({
    required this.weekStart,
    required this.weekEnd,
    required this.days,
  });

  final DateTime weekStart;
  final DateTime weekEnd;
  final List<MealMenuDay> days;

  bool includes(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return !day.isBefore(weekStart) && !day.isAfter(weekEnd);
  }

  MealMenuDay? dayFor(DateTime date) {
    for (final day in days) {
      if (day.weekday == date.weekday) return day;
    }
    return null;
  }
}

class MealMenuDay {
  const MealMenuDay({
    required this.weekday,
    required this.name,
    required this.meals,
  });

  final int weekday;
  final String name;
  final List<String> meals;
}
