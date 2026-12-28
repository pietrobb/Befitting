import 'package:flutter/material.dart';

import 'ai_page.dart';
import 'app_data.dart';
import 'data_page.dart';
import 'design.dart';
import 'profile_page.dart';
import 'recipes_page.dart';
import 'reminders_page.dart';
import 'tracking_settings_page.dart';

/// Menu s tromi bodkami, rovnaké na všetkých hlavných obrazovkách.
class AppMenu extends StatelessWidget {
  const AppMenu(this.app, {super.key});

  final AppData app;

  @override
  Widget build(BuildContext context) => PopupMenuButton<Widget Function()>(
    tooltip: 'Menu',
    color: Colors.white,
    icon: const Icon(Icons.more_vert_rounded, color: Palette.ink),
    onSelected: (page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page())),
    itemBuilder: (_) => [
      _item(Icons.person_outline_rounded, 'Moje údaje a ciele', () => ProfilePage(app)),
      _item(Icons.soup_kitchen_outlined, 'Potraviny a recepty', () => FoodsPage(app)),
      _item(Icons.auto_awesome_outlined, 'AI a kľúč', () => AiPage(app)),
      _item(Icons.directions_walk_rounded, 'Sledovanie pohybu', () => TrackingSettingsPage(app)),
      _item(Icons.notifications_none_rounded, 'Pripomienky', () => RemindersPage(app)),
      _item(Icons.folder_outlined, 'Dáta a zálohy', () => DataPage(app)),
    ],
  );

  static PopupMenuItem<Widget Function()> _item(IconData icon, String label, Widget Function() page) => PopupMenuItem(
    value: page,
    child: Row(
      spacing: 14,
      children: [
        Icon(icon, color: Palette.ink),
        Flexible(child: Text(label, style: body(16, weight: 600))),
      ],
    ),
  );
}
