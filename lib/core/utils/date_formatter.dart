import 'package:intl/intl.dart';

/// Utilitas format tanggal berbahasa Indonesia sesuai NFR-10 (`dd MMM yyyy`).
class DateFormatter {
  DateFormatter._();

  static String formatShort(DateTime date) {
    return DateFormat('dd MMM yyyy', 'id_ID').format(date.toLocal());
  }

  static String formatCompact(DateTime date) {
    return DateFormat('dd MMM', 'id_ID').format(date.toLocal());
  }

  static String formatDateOnlyForDb(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String formatRelative(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime.toLocal());
    if (diff.inSeconds < 60) return 'Baru saja';
    if (diff.inMinutes < 60) return '${diff.inMinutes} menit lalu';
    if (diff.inHours < 24) return '${diff.inHours} jam lalu';
    if (diff.inDays < 7) return '${diff.inDays} hari lalu';
    return formatShort(dateTime);
  }
}
