import 'package:befitting_core/befitting_core.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_data.dart';
import 'design.dart';
import 'settings_ui.dart';
import 'track_view.dart';

/// Poskytovateľ AI, kľúč používateľa a model.
class AiPage extends StatefulWidget {
  const AiPage(this.app, {super.key});

  final AppData app;

  @override
  State<AiPage> createState() => _AiPageState();
}

class _AiPageState extends State<AiPage> {
  AppData get _app => widget.app;

  final _key = TextEditingController();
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
    _key.dispose();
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
        LlmFailure.unauthorized || LlmFailure.rejected => 'Poskytovateľ kľúč odmietol.',
        LlmFailure.offline => 'Kľúč sa nedá overiť bez internetu.',
        _ => 'Overenie sa nepodarilo, skúste to o chvíľu.',
      };
    }
    if (mounted) setState(() => _testing = false);
  }

  Future<void> _setProvider(LlmProvider p) async {
    await _app.setProvider(p);
    setState(() {
      _models = const [];
      _keyError = null;
    });
    if (_app.hasAi) await _loadModels();
  }

  @override
  Widget build(BuildContext context) => SettingsScaffold('AI a kľúč', _content());

  List<Widget> _content() {
    final provider = _app.provider;
    final usage = _app.usage;
    return [
      const SizedBox(height: 12),
      DropdownButtonFormField<LlmProvider>(
        initialValue: provider,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Poskytovateľ'),
        items: [for (final p in LlmProvider.values) DropdownMenuItem(value: p, child: Text(p.label))],
        onChanged: (p) => _setProvider(p!),
      ),
      const SizedBox(height: 12),
      if (_app.hasAi) ...[
        Row(
          spacing: 8,
          children: [
            const Icon(Icons.check_circle_outline, color: Palette.hillGreen),
            Expanded(child: Text('Kľúč je uložený v telefóne', style: body(15, weight: 600))),
            TextButton(
              onPressed: () async {
                await _app.forgetKey();
                if (mounted) setState(() => _models = const []);
              },
              child: const Text('Odstrániť'),
            ),
          ],
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('${provider.name} ${_app.model} ${_models.length}'),
          initialValue: _app.model,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Model'),
          items: [
            for (final m in {_app.model, ..._models}) DropdownMenuItem(value: m, child: Text(m)),
          ],
          onChanged: (m) => setState(() => _app.setModel(m!)),
        ),
        const SizedBox(height: 12),
        Text(
          'Tento mesiac: ${usage.calls} volaní, ${grouped(usage.input)} tokenov odoslaných'
          '${usage.cached > 0 ? ' (z toho ${grouped(usage.cached)} zľavnených z cache)' : ''}'
          ' a ${grouped(usage.output)} prijatých.',
          style: body(14),
        ),
      ] else ...[
        TextField(
          controller: _key,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(labelText: 'Váš kľúč API', errorText: _keyError),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () => launchUrl(Uri.parse(provider.keyUrl), mode: LaunchMode.externalApplication),
              child: const Text('Získať kľúč'),
            ),
            FilledButton(
              onPressed: _testing || _key.text.trim().isEmpty ? null : _saveKey,
              child: Text(_testing ? 'Overujem…' : 'Overiť a uložiť'),
            ),
          ],
        ),
      ],
      const SizedBox(height: 12),
      Text(
        'Poskytovateľovi sa posiela text a fotky jedla, čas a názvy vašich potravín. Váha, trasy ani meno nie. '
        'Z fotiek sa pred odoslaním odstráni poloha. Pri bezplatných kľúčoch môže poskytovateľ údaje použiť na '
        'zlepšovanie svojich služieb.',
        style: body(13),
      ),
    ];
  }
}
