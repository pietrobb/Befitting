import 'dart:io';

import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';

import 'about_page.dart';
import 'ai_page.dart';
import 'app_data.dart';
import 'commentator.dart';
import 'data_page.dart';
import 'design.dart';
import 'health_page.dart';
import 'language.dart';
import 'look.dart';
import 'meal_search_page.dart';
import 'profile_page.dart';
import 'recipes_page.dart';
import 'reminders_page.dart';
import 'tracking_settings_page.dart';
import 'trash_page.dart';

/// Menu s tromi bodkami, rovnaké na všetkých hlavných obrazovkách.
class AppMenu extends StatelessWidget {
  const AppMenu(this.app, {super.key});

  final AppData app;

  @override
  Widget build(BuildContext context) => PopupMenuButton<Widget Function()>(
    tooltip: tr('Menu'),
    color: Palette.surface,
    icon: Icon(Icons.more_vert_rounded, color: Palette.ink),
    onSelected: (page) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page())),
    itemBuilder: (_) => [
      _item(Icons.person_outline_rounded, tr('Moje údaje a ciele'), () => ProfilePage(app)),
      _item(Icons.theater_comedy_outlined, tr('Komentátor'), () => CommentatorPage(app)),
      _item(Icons.search_rounded, tr('Hľadať v jedlách'), () => MealSearchPage(app)),
      _item(Icons.soup_kitchen_outlined, tr('Potraviny a recepty'), () => FoodsPage(app)),
      _item(Icons.auto_awesome_outlined, tr('AI a kľúč'), () => AiPage(app)),
      _item(Icons.directions_walk_rounded, tr('Sledovanie pohybu'), () => TrackingSettingsPage(app)),
      if (!Platform.isIOS) _item(Icons.favorite_border_rounded, 'Health Connect', () => HealthPage(app)),
      _item(Icons.notifications_none_rounded, tr('Pripomienky'), () => RemindersPage(app)),
      _item(Icons.dark_mode_outlined, tr('Vzhľad'), () => LookPage(app)),
      _item(Icons.translate_rounded, tr('Jazyk'), () => LanguagePage(app)),
      _item(Icons.folder_outlined, tr('Dáta a zálohy'), () => DataPage(app)),
      _item(Icons.delete_outline_rounded, tr('Kôš'), () => TrashPage(app)),
      _item(Icons.info_outline_rounded, tr('O appke'), () => const AboutPage()),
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
