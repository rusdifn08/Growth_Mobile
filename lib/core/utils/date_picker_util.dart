import 'package:flutter/material.dart';

Future<DateTime?> showCustomDateTimePicker(BuildContext context, {DateTime? initialDate}) async {
  DateTime selectedDate = initialDate ?? DateTime.now();

  final DateTime? date = await showDatePicker(
    context: context,
    initialDate: selectedDate,
    firstDate: DateTime.now().subtract(const Duration(days: 365)),
    lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    builder: (context, child) {
      return Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: Color(0xFF6B4EFF),
            onPrimary: Colors.white,
            onSurface: Colors.black87,
          ),
          textButtonTheme: TextButtonThemeData(
            style: TextButton.styleFrom(foregroundColor: const Color(0xFF6B4EFF)),
          ),
        ),
        child: child!,
      );
    },
  );

  if (date == null) return null;

  if (context.mounted) {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selectedDate),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF6B4EFF),
              onSurface: Colors.black87,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF6B4EFF)),
            ),
          ),
          child: child!,
        );
      },
    );

    if (time == null) return date; // Or return null if time is strictly required. Returning date keeps the flow friendly.
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }
  return date;
}
