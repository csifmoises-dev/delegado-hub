import 'package:material_ui/material_ui.dart';

import 'census_google.dart';
import 'census_page.dart';
import 'census_source.dart';

class CensusHubPage extends StatelessWidget {
  const CensusHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Censo'),
        actions: [
          IconButton(
            tooltip: 'Cambiar cuenta de Google',
            icon: const Icon(Icons.switch_account),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await signOutGoogle();
              messenger.showSnackBar(
                const SnackBar(
                  content: Text(
                    'Sesión olvidada. Al abrir un censo se pedirá iniciar sesión.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              for (final s in censusSources) ...[
                _CensusButton(source: s),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CensusButton extends StatelessWidget {
  const _CensusButton({required this.source});

  final CensusSource source;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.primary.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => CensusPage(source: source))),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                child: Icon(source.icon, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      source.title,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(source.subtitle, style: text.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}
