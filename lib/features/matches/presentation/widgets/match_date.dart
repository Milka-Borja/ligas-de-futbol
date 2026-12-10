import 'package:flutter/material.dart';

String formatSelectedDate(DateTime date) {
  const weekdays = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  const months = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  final year = date.year == DateTime.now().year ? '' : ' ${date.year}';
  final formatted =
      '${weekdays[date.weekday - 1]}, ${date.day} '
      '${months[date.month - 1]}$year';
  return DateUtils.isSameDay(date, DateTime.now())
      ? 'Hoy · $formatted'
      : formatted;
}

String formatMatchDateTime(DateTime kickoff) {
  final local = kickoff.toLocal();
  return '${local.year.toString().padLeft(4, '0')}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')} '
      '${formatMatchTime(kickoff)}';
}

String formatMatchTime(DateTime kickoff) {
  final local = kickoff.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}
