import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_data.dart';
import 'design.dart';
import 'outbox.dart';
import 'settings_ui.dart';

/// Prihlásenie do Open Food Facts, `true` = podarilo sa.
Future<bool> askFactsAccount(BuildContext context, AppData app) async =>
    await showDialog<bool>(context: context, builder: (_) => _SignIn(app)) ?? false;

/// Čo sa stalo s odosielaným výrobkom.
String sentText(LookupException? problem) => switch (problem?.failure) {
  null => tr('Výrobok je vo verejnej databáze. Ďakujeme!'),
  LookupFailure.offline || LookupFailure.busy => tr('Do databázy sa výrobok odošle neskôr.'),
  LookupFailure.unauthorized => tr('Open Food Facts odmietlo prihlásenie. Prihláste sa znova v časti „{0}“.', [
    tr('Potraviny a recepty'),
  ]),
  LookupFailure.rejected => tr('Databáza výrobok neprijala: {0}', [problem!.detail]),
};

class _SignIn extends StatefulWidget {
  const _SignIn(this.app);

  final AppData app;

  @override
  State<_SignIn> createState() => _SignInState();
}

class _SignInState extends State<_SignIn> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _testing = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _testing = true;
      _error = null;
    });
    try {
      await widget.app.signInFacts((user: _user.text.trim(), password: _password.text));
      TextInput.finishAutofillContext();
      if (mounted) Navigator.pop(context, true);
      return;
    } on LookupException catch (e) {
      _error = switch (e.failure) {
        LookupFailure.unauthorized => tr('Meno alebo heslo nesedí.'),
        LookupFailure.offline => tr('Prihlásiť sa dá len s internetom.'),
        _ => tr('Overenie sa nepodarilo, skúste to o chvíľu.'),
      };
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Open Food Facts'),
    content: AutofillGroup(
      // Zrušené okno nemá ponúkať uloženie nedopísaného hesla.
      onDisposeAction: AutofillContextAction.cancel,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('Na pridávanie výrobkov treba bezplatný účet. Heslo sa uloží len v tomto telefóne.'),
              style: body(14),
            ),
            TextField(
              controller: _user,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: tr('Používateľské meno, nie e-mail')),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _password,
              autofillHints: const [AutofillHints.password],
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: tr('Heslo'), errorText: _error, errorMaxLines: 3),
              onChanged: (_) => setState(() {}),
            ),
            TextButton(
              onPressed: () =>
                  launchUrl(Uri.parse('${FoodFacts.site}/cgi/oidc_signin.pl'), mode: LaunchMode.externalApplication),
              child: Text(tr('Vytvoriť účet')),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Zrušiť'))),
      TextButton(
        onPressed: _testing || _user.text.trim().isEmpty || _password.text.isEmpty ? null : _save,
        child: Text(_testing ? tr('Overujem…') : tr('Prihlásiť')),
      ),
    ],
  );
}

/// Účet a neodoslané výrobky na obrazovke Potraviny a recepty.
class FactsSection extends StatelessWidget {
  const FactsSection(this.app, {super.key});

  final AppData app;

  Future<void> _send(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = await app.sendProducts();
    messenger.showSnackBar(SnackBar(content: Text(sentText(problem))));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final waiting = app.outbox.length;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SettingsTitle('Open Food Facts'),
          if (app.factsAccount case final a?)
            Row(
              children: [
                Expanded(child: Text(tr('Prihlásený: {0}', [a.user]), style: body(15, weight: 600))),
                TextButton(onPressed: app.forgetFacts, child: Text(tr('Odhlásiť'))),
              ],
            )
          else
            SettingsAction(
              Icons.login_rounded,
              tr('Prihlásiť'),
              tr('aby ste mohli chýbajúce výrobky pridávať do verejnej databázy'),
              () async {
                if (await askFactsAccount(context, app) && context.mounted && app.outbox.length > 0) {
                  await _send(context);
                }
              },
            ),
          if (waiting > 0)
            SettingsAction(
              Icons.cloud_upload_outlined,
              tr('Čaká na odoslanie: {0}', [waiting]),
              tr('Ťuknutím to skúsite znova.'),
              app.factsAccount == null ? null : () => _send(context),
            ),
        ],
      );
    },
  );
}
