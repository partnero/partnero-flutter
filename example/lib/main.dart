import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:partnero/partnero.dart';

void main() {
  runApp(const MaterialApp(title: 'Partnero example', home: ClaimScreen()));
}

class ClaimScreen extends StatefulWidget {
  const ClaimScreen({super.key});

  @override
  State<ClaimScreen> createState() => _ClaimScreenState();
}

class _ClaimScreenState extends State<ClaimScreen> {
  final _programId = TextEditingController();
  final _appUserId = TextEditingController(text: 'demo_user_1');
  final _code = TextEditingController();
  final _log = <String>[];
  StreamSubscription<Uri>? _links;
  bool _configured = false;

  @override
  void dispose() {
    _links?.cancel();
    _programId.dispose();
    _appUserId.dispose();
    _code.dispose();
    super.dispose();
  }

  void _write(String line) {
    setState(() => _log.insert(0, line));
  }

  Future<void> _run(String label, Future<ClaimResult?> Function() claim) async {
    try {
      final result = await claim();
      _write('$label: ${result == null ? 'nothing to claim' : '${result.status.name} (${result.appUserId})'}');
    } on PartneroException catch (e) {
      _write('$label: ${e.code.platformCode}${e.field == null ? '' : ' (${e.field!.name})'}: ${e.message}');
    } catch (e) {
      _write('$label: $e');
    }
  }

  Future<void> _configure() async {
    try {
      await Partnero.configure(programId: _programId.text.trim());
    } catch (e) {
      _write('Configure: $e');
      return;
    }

    _write('Configured for ${_programId.text.trim()}');
    setState(() => _configured = true);

    // Links that open the app, such as partnerodemo://claim?partnero_code=CODE&partnero_click=CLICK_ID.
    _links ??= AppLinks().uriLinkStream.listen((url) {
      _run('Link $url', () => Partnero.claimUrl(url: url, appUserId: _appUserId.text.trim()));
    });
  }

  @override
  Widget build(BuildContext context) {
    final android = defaultTargetPlatform == TargetPlatform.android;

    return Scaffold(
      appBar: AppBar(title: const Text('Partnero Flutter')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _programId,
            decoration: const InputDecoration(labelText: 'Program ID', hintText: 'YOUR_PROGRAM_ID'),
            autocorrect: false,
          ),
          const SizedBox(height: 8),
          FilledButton(onPressed: _configure, child: const Text('Configure')),
          const SizedBox(height: 16),
          TextField(
            controller: _appUserId,
            decoration: const InputDecoration(labelText: 'App user ID'),
            autocorrect: false,
          ),
          TextField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Referral code', hintText: 'DANIEL20'),
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _configured
                ? () => _run(
                    'Code ${_code.text.trim()}',
                    () => Partnero.claim(code: _code.text.trim(), appUserId: _appUserId.text.trim()),
                  )
                : null,
            child: const Text('Claim code'),
          ),
          if (android)
            OutlinedButton(
              onPressed: _configured
                  ? () => _run(
                      'Install referrer',
                      () => Partnero.claimFromInstallReferrer(appUserId: _appUserId.text.trim()),
                    )
                  : null,
              child: const Text('Claim install referrer'),
            ),
          const SizedBox(height: 16),
          const Text('Links such as partnerodemo://claim?partnero_code=CODE are claimed when they open the app.'),
          const SizedBox(height: 16),
          for (final line in _log) Text(line, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
        ],
      ),
    );
  }
}
