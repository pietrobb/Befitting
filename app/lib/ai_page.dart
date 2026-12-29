import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_data.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';
import 'tracking.dart';

/// Poskytovateľ AI, kľúč používateľa alebo adresa jeho servera, a model.
class AiPage extends StatefulWidget {
  const AiPage(this.app, {super.key});

  final AppData app;

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  AppData get _app => widget.app;

  final _key = TextEditingController();
  final _server = TextEditingController();
  bool _testing = false;
  String? _keyError;
  List<String> _models = const [];

  @override
  void initState() {
    super.initState();
    if (_app.hasAi) _loadModels();
  }

  @override
  void dispose() {
    _app.chatGpt.cancel();
    _key.dispose();
    _server.dispose();
    super.dispose();
  }

  Future<void> _loadModels() async {
    try {
      final m = await _app.models();
      if (mounted) setState(() => _models = m);
    } on LlmException {
      return; // Zoznam je len ponuka, zvolený model platí aj bez neho.
    }
  }

  Future<void> _saveKey() async {
    setState(() {
      _testing = true;
      _keyError = null;
    });
    try {
      _models = await _app.saveKey(_key.text.trim());
      _key.clear();
    } on LlmException catch (e) {
      _keyError = switch (e.failure) {
        LlmFailure.unauthorized || LlmFailure.rejected => tr('Poskytovateľ kľúč odmietol.'),
        LlmFailure.offline => tr('Kľúč sa nedá overiť bez internetu.'),
        _ => tr('Overenie sa nepodarilo, skúste to o chvíľu.'),
      };
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _saveServer() async {
    final url = serverUrl(_server.text);
    if (url == null) {
      setState(() => _keyError = tr('Zadajte adresu v domácej sieti, alebo takú, čo sa začína https://.'));
      return;
    }
    setState(() {
      _testing = true;
      _keyError = null;
    });
    try {
      _models = await _app.saveServer(url, _key.text.trim());
      _key.clear();
      _server.clear();
    } on LlmException catch (e) {
      _keyError = switch (e.failure) {
        LlmFailure.unauthorized => tr('Server chce iný kľúč.'),
        LlmFailure.offline || LlmFailure.timeout => tr('Server neodpovedá. Beží a je telefón v rovnakej sieti?'),
        LlmFailure.modelGone => tr('Server odpovedá, ale nemá žiadny vhodný model.'),
        _ => tr('Na tejto adrese nie je server s rozhraním OpenAI.'),
      };
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _signIn() async {
    setState(() {
      _testing = true;
      _keyError = null;
    });
    var done = false;
    try {
      _models = await _app.signInChatGpt((url) async {
        if (!await launchUrl(url, mode: LaunchMode.inAppBrowserView)) {
          throw SignInException(SignInFailure.failed, tr('prehliadač'));
        }
      }, donePage: tr('Hotovo, vráťte sa do appky Befitting.'));
      done = true;
    } on SignInException catch (e) {
      _keyError = switch (e.failure) {
        SignInFailure.cancelled => null,
        SignInFailure.planNotAllowed => tr(
          'Prihlásenie prešlo, ale bez povolenia používať predplatné. Skúste to znova a povoľte ho.',
        ),
        SignInFailure.offline => tr('Prihlásiť sa dá len s internetom.'),
        SignInFailure.failed => tr('Prihlásenie sa nepodarilo ({0}). Skúste to znova.', [tr(e.detail)]),
      };
    } on PlatformException catch (e) {
      _keyError = tr('Prehliadač sa nedá otvoriť ({0}).', [e.message]);
    }
    if (!mounted) return;
    setState(() => _testing = false);
    if (!done) return;
    await Tracking.comeBack();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('Používate svoje predplatné ChatGPT')),
        content: Text(
          tr(
            'Jedlá odteraz spracúva ChatGPT v rámci vášho predplatného. Koľko z neho smie Befitting minúť, nastavíte v ChatGPT.',
          ),
        ),
        actions: [
          TextButton(onPressed: _openUsage, child: Text(tr('Spravovať spotrebu'))),
          FilledButton(onPressed: () => Navigator.pop(context), child: Text(tr('Rozumiem'))),
        ],
      ),
    );
  }

  static Future<void> _openUsage() =>
      launchUrl(Uri.parse('https://chatgpt.com/settings/usage'), mode: LaunchMode.externalApplication);

  Future<void> _setProvider(LlmProvider p) async {
    _app.chatGpt.cancel();
    await _app.setProvider(p);
    setState(() {
      _models = const [];
      _keyError = null;
      _key.clear();
    });
    if (_app.hasAi) await _loadModels();
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold(tr('AI a kľúč'), _content());

  List<Widget> _content() {
    final provider = _app.provider;
    final usage = _app.usage;
    final local = provider == LlmProvider.local;
    final plan = provider == LlmProvider.chatgpt;
    final account = _app.chatGptAccount;
    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<LlmProvider>(
        initialValue: provider,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('Poskytovateľ')),
        items: [
          for (final p in LlmProvider.values)
            DropdownMenuItem(
              value: p,
              child: Text(p == LlmProvider.chatgpt ? tr('ChatGPT (vaše predplatné)') : tr(p.label)),
            ),
        ],
        onChanged: (p) => _setProvider(p!),
      ),
      const SizedBox(height: 12),
      if (_app.hasAi) ...[
        Row(
          spacing: 8,
          children: [
            Icon(Icons.check_circle_outline, color: Palette.hillGreen),
            Expanded(
              child: Text(
                local
                    ? _app.server!
                    : plan
                    ? tr('Používa sa predplatné ChatGPT{0}', [account?.email == null ? '' : '\n${account!.email}'])
                    : tr('Kľúč je uložený v telefóne'),
                style: body(15, weight: 600),
              ),
            ),
            TextButton(
              onPressed: () async {
                await _app.forgetKey();
                if (mounted) setState(() => _models = const []);
              },
              child: Text(plan ? tr('Odhlásiť') : tr('Odstrániť')),
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('${provider.name} ${_app.model} ${_models.length}'),
          initialValue: _app.model,
          isExpanded: true,
          decoration: InputDecoration(labelText: tr('Model')),
          items: [
            for (final m in {_app.model, ..._models}) DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (m) => setState(() => _app.setModel(m!)),
        ),
        const SizedBox(height: 12),
        Text(
          tr('Tento mesiac: {0} volaní, {1} tokenov odoslaných{2} a {3} prijatých.', [
            usage.calls,
            grouped(usage.input),
            usage.cached > 0 ? tr(' (z toho {0} zľavnených z cache)', [grouped(usage.cached)]) : '',
            grouped(usage.output),
          ]),
          style: body(14),
        ),
        if (plan)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(onPressed: _openUsage, child: Text(tr('Spravovať spotrebu'))),
          ),
      ] else if (plan) ...[
        Text(
          tr('Ak máte ChatGPT, nepotrebujete žiadny kľúč. Prihlásite sa v prehliadači, heslo appka nevidí.'),
          style: body(15),
        ),
        const SizedBox(height: 12),
        FilledButton(
          style: Palette.dark
              ? null
              : FilledButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
          onPressed: _testing ? null : _signIn,
          child: Text(_testing ? tr('Čakám na prihlásenie…') : tr('Pokračovať cez ChatGPT')),
        ),
        if (_testing) TextButton(onPressed: _app.chatGpt.cancel, child: Text(tr('Zrušiť'))),
        if (!_testing && account != null)
          TextButton(
            onPressed: () async {
              await _app.forgetChatGptAccount();
              if (mounted) setState(() {});
            },
            child: Text(tr('Použiť iný účet než {0}', [account.email ?? tr('doterajší')])),
          ),
        if (_keyError case final e?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(e, style: body(14).copyWith(color: Theme.of(context).colorScheme.error)),
          ),
      ] else if (local) ...[
        TextField(
          controller: _server,
          keyboardType: TextInputType.url,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            labelText: tr('Adresa servera'),
            hintText: '192.168.1.10:11434',
            errorText: _keyError,
            errorMaxLines: 3,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: tr('Kľúč, ak ho server chce')),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: _testing || _server.text.trim().isEmpty ? null : _saveServer,
            child: Text(_testing ? tr('Overujem…') : tr('Overiť a uložiť')),
          ),
        ),
      ] else ...[
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: tr('Váš kľúč API'), errorText: _keyError),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => launchUrl(Uri.parse(provider.keyUrl), mode: LaunchMode.externalApplication),
              child: Text(tr('Získať kľúč')),
            ),
            FilledButton(
              onPressed: _testing || _key.text.trim().isEmpty ? null : _saveKey,
              child: Text(_testing ? tr('Overujem…') : tr('Overiť a uložiť')),
            ),
          ],
        ),
      ],
      if (_app.hasAi)
        SettingsSwitch(
          tr('Súhlas s odosielaním'),
          _app.aiConsent,
          (on) {
            setState(() => _app.aiConsent = on);
            if (on) _app.processWaiting();
          },
          note: tr('Bez súhlasu sa AI nepošle nič. Čo sa posiela, je napísané nižšie.'),
        ),
      const SizedBox(height: 12),
      Text(
        local
            ? tr(
                'Model beží na vašom počítači, napríklad v programe Ollama. Posiela sa mu text a fotky jedla, čas a názvy vašich potravín. Váha, trasy ani meno nie. Malé modely sa mýlia častejšie, množstvá skontrolujte.',
              )
            : plan
            ? tr(
                'Do ChatGPT sa posiela text a fotky jedla, čas a názvy vašich potravín. Váha ani trasy nie. Z fotiek sa pred odoslaním odstráni poloha. Prihlásenie zostáva len v tomto telefóne a v zálohe nie je.',
              )
            : tr(
                'Poskytovateľovi sa posiela text a fotky jedla, čas a názvy vašich potravín. Váha, trasy ani meno nie. Z fotiek sa pred odoslaním odstráni poloha. Pri bezplatných kľúčoch môže poskytovateľ údaje použiť na zlepšovanie svojich služieb.',
              ),
        style: body(13),
      ),
    ];
  }
}
