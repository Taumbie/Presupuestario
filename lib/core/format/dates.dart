import 'package:intl/intl.dart';

class DateFormats {
  DateFormats._();

  static final DateFormat shortEs = DateFormat('dd-MM-yyyy', 'es_CL');
  static final DateFormat longEs = DateFormat("d 'de' MMMM 'de' y", 'es_CL');
  static final DateFormat listEs = DateFormat("d 'de' MMM, y", 'es_CL');
  static final DateFormat timestampEs = DateFormat("d 'de' MMM, y HH:mm", 'es_CL');

  static String short(DateTime date) => shortEs.format(date);
  static String long(DateTime date) => longEs.format(date);
  static String list(DateTime date) => listEs.format(date);
  static String timestamp(DateTime date) => timestampEs.format(date);
}
