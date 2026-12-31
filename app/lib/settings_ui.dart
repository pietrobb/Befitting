import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'design.dart';

/// Spoločný vzhľad obrazoviek z menu.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold(this.title, this.children, {super.key});

  final String title;

  /// `null`, kým sa načítava.
  final List<Widget>? children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      backgroundColor: Palette.pinkPage,
      scrolledUnderElevation: 0,
      title: Text(title, style: display(24, weight: 800)),
    ),
    body: children == null
        ? null
        : SafeArea(
            top: false,
            bottom: false,
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 24 + MediaQuery.paddingOf(context).bottom),
              children: children!,
            ),
          ),
  );
}

class SettingsTitle extends StatelessWidget {
  const SettingsTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 6),
    child: Text(text, style: display(20)),
  );
}

/// Údaj, ktorý sa ťuknutím zmení.
class SettingsValue extends StatelessWidget {
  const SettingsValue(this.label, this.value, this.onTap, {super.key});

  final String label;
  final String? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label, style: body(16, weight: 600)),
    trailing: Text(value ?? tr('zadať'), style: value == null ? body(15) : display(18)),
    onTap: onTap,
  );
}

class SettingsSwitch extends StatelessWidget {
  const SettingsSwitch(this.label, this.value, this.onChanged, {this.note, super.key});

  final String label;
  final String? note;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    activeTrackColor: Palette.hillGreen,
    title: Text(label, style: body(16, weight: 600)),
    subtitle: note == null ? null : Text(note!, style: body(13)),
    value: value,
    onChanged: onChanged,
  );
}

/// Riadok, ktorý niečo spraví alebo otvorí.
class SettingsAction extends StatelessWidget {
  const SettingsAction(this.icon, this.label, this.note, this.onTap, {super.key});

  final IconData icon;
  final String label;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    enabled: onTap != null,
    leading: Icon(icon, color: Palette.ink),
    title: Text(label, style: body(16, weight: 600)),
    subtitle: note == null ? null : Text(note!, style: body(13)),
    onTap: onTap,
  );
}

class SettingsNote extends StatelessWidget {
  const SettingsNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: Text(text, style: body(13)),
  );
}

/// Výber času v 24-hodinovom tvare.
Future<TimeOfDay?> askTime(BuildContext context, TimeOfDay time, String title) => showTimePicker(
  context: context,
  initialTime: time,
  helpText: title,
  cancelText: tr('Zrušiť'),
  confirmText: tr('Vybrať'),
  hourLabelText: tr('Hodina'),
  minuteLabelText: tr('Minúta'),
  builder: (context, child) =>
      MediaQuery(data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true), child: child!),
);

Future<bool> confirm(BuildContext context, {required String title, required String text, required String yes}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(text, style: body(15))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Zrušiť'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(yes)),
        ],
      ),
    ) ??
    false;
