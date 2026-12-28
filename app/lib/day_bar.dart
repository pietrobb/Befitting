import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'app_data.dart';
import 'design.dart';

const _weekdays = ['Pondelok', 'Utorok', 'Streda', 'Štvrtok', 'Piatok', 'Sobota', 'Nedeľa'];
String weekdayName(DateTime d) => tr(_weekdays[d.weekday - 1]);

const _shortWeekdays = ['Po', 'Ut', 'St', 'Št', 'Pi', 'So', 'Ne'];
String shortWeekday(int fromMonday) => tr(_shortWeekdays[fromMonday]);

/// „Dnes“, „Včera“, „Predvčerom“, inak deň v týždni.
String dayName(DateTime day, DateTime today) => switch (today.difference(day).inDays) {
  0 => tr('Dnes'),
  1 => tr('Včera'),
  2 => tr('Predvčerom'),
  _ => weekdayName(day),
};

/// Dátum pod názvom dňa, rok len keď nie je tento.
String dayDate(DateTime day, DateTime today) {
  final date = shortDate(day, today);
  if (today.difference(day).inDays >= 3) return date;
  // Nemčina píše dni s veľkým písmenom aj uprostred vety, na začiatku riadku je veľké v poriadku všade.
  final name = weekdayName(day);
  return '${I18n.language == 'sk' || I18n.language == 'cs' ? name.toLowerCase() : name} $date';
}

/// Prepínač dňa: šípkami, potiahnutím ([DaySwipe]) alebo z kalendára po ťuknutí na názov.
class DayBar extends StatelessWidget {
  const DayBar(this.app, {this.actions = const [], super.key});

  final AppData app;
  final List<Widget> actions;

  Future<void> _pick(BuildContext context) async {
    final (day, today) = (app.day, app.today);
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(day.year, day.month, day.day),
      firstDate: DateTime(today.year - 5),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (d != null) app.showDay(DateTime.utc(d.year, d.month, d.day));
  }

  @override
  Widget build(BuildContext context) {
    final (day, today) = (app.day, app.today);
    Widget arrow(IconData icon, String label, int days, {bool on = true}) => IconButton(
      constraints: const BoxConstraints(minWidth: 40, minHeight: 48),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(foregroundColor: Palette.ink, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      tooltip: label,
      onPressed: on ? () => app.showDay(day.add(Duration(days: days))) : null,
      icon: Icon(icon, size: 30),
    );
    return Row(
      children: [
        arrow(Icons.chevron_left_rounded, tr('Predchádzajúci deň'), -1),
        Expanded(
          child: Semantics(
            button: true,
            hint: tr('Vybrať deň z kalendára'),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _pick(context),
              child: SizedBox(
                height: 52,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dayName(day, today), style: display(26, weight: 800).copyWith(height: 1.1)),
                      Text(dayDate(day, today), style: body(13, weight: 600)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        arrow(Icons.chevron_right_rounded, tr('Nasledujúci deň'), 1, on: day.isBefore(today)),
        ...actions,
      ],
    );
  }
}

/// Potiahnutie doprava ukáže starší deň, doľava novší.
class DaySwipe extends StatelessWidget {
  const DaySwipe(this.app, {required this.child, super.key});

  final AppData app;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onHorizontalDragEnd: (d) {
      final v = d.primaryVelocity ?? 0;
      if (v.abs() > 300) app.showDay(app.day.add(Duration(days: v > 0 ? -1 : 1)));
    },
    child: child,
  );
}
