import 'package:intl/intl.dart';

class HabitDateUtils {
  static final DateFormat _storageFormat = DateFormat('yyyy-MM-dd');

  static String dateKey(DateTime date) =>
      _storageFormat.format(DateTime(date.year, date.month, date.day));

  static String displayDate(DateTime date) =>
      DateFormat('EEEE, MMMM d').format(date);

  static String displayShortDate(String dateKey) =>
      DateFormat('MMM d, yyyy').format(_storageFormat.parse(dateKey));
}
