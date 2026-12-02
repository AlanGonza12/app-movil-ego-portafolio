import 'package:flutter/material.dart';
import '../../data/user_preferences.dart';

class ProfileScreen extends StatelessWidget {
  final UserPreferences preferences;
  const ProfileScreen({super.key, required this.preferences});

  String _capitalize(String s) =>
      s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : s;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = preferences;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi Perfil'),
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Hero header ──────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(32),
                  bottomRight: Radius.circular(32),
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 52,
                    backgroundColor: cs.primary,
                    child: Text(
                      p.name.isNotEmpty ? p.name[0].toUpperCase() : 'U',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.bold,
                        color: cs.onPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    p.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: cs.onPrimaryContainer,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.email,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // ── Content ──────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Personal info
                  _SectionTitle('Información Personal'),
                  const SizedBox(height: 12),
                  _OutlinedCard(
                    children: [
                      _InfoRow(
                        icon: Icons.cake_outlined,
                        label: 'Edad',
                        value: '${p.age} años',
                      ),
                      const _CardDivider(),
                      _InfoRow(
                        icon: Icons.info_outline,
                        label: 'Biografía',
                        value: p.bio.isNotEmpty ? p.bio : '—',
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Visual preferences
                  _SectionTitle('Preferencias Visuales'),
                  const SizedBox(height: 12),
                  _OutlinedCard(
                    children: [
                      _InfoRow(
                        icon: Icons.brightness_6_outlined,
                        label: 'Tema',
                        value: _capitalize(p.theme),
                      ),
                      const _CardDivider(),
                      _InfoRow(
                        icon: Icons.color_lens_outlined,
                        label: 'Color principal',
                        value: _capitalize(p.primaryColor),
                        trailing: _ColorDot(p.primaryColor),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Notification preferences
                  _SectionTitle('Preferencias de Notificación'),
                  const SizedBox(height: 12),
                  _OutlinedCard(
                    children: [
                      _InfoRow(
                        icon: p.notificationsEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        label: 'Notificaciones generales',
                        value: p.notificationsEnabled
                            ? 'Activadas'
                            : 'Desactivadas',
                      ),
                      if (p.notificationsEnabled) ...[
                        const _CardDivider(),
                        _NotifTypesRow(preferences: p),
                      ],
                    ],
                  ),

                  const SizedBox(height: 36),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Shared helpers ──────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
    );
  }
}

class _OutlinedCard extends StatelessWidget {
  final List<Widget> children;
  const _OutlinedCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(children: children),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 16, endIndent: 16);
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(value, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final String colorName;
  const _ColorDot(this.colorName);

  Color _toColor() {
    switch (colorName) {
      case 'verde':
        return Colors.green;
      case 'naranja':
        return Colors.orange;
      default:
        return Colors.blue;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    width: 20,
    height: 20,
    decoration: BoxDecoration(
      color: _toColor(),
      shape: BoxShape.circle,
      border: Border.all(
        color: Theme.of(context).colorScheme.outline,
        width: 1.5,
      ),
    ),
  );
}

class _NotifTypesRow extends StatelessWidget {
  final UserPreferences preferences;
  const _NotifTypesRow({required this.preferences});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = <String>[];
    if (preferences.promotions) active.add('Promociones');
    if (preferences.reminders) active.add('Recordatorios');
    if (preferences.criticalAlerts) active.add('Alertas críticas');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tipos activos',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: active.isEmpty
                ? [
                    Chip(
                      label: const Text('Ninguno'),
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                    ),
                  ]
                : active
                      .map(
                        (t) => Chip(
                          label: Text(t),
                          backgroundColor: theme.colorScheme.secondaryContainer,
                          labelStyle: TextStyle(
                            color: theme.colorScheme.onSecondaryContainer,
                          ),
                        ),
                      )
                      .toList(),
          ),
        ],
      ),
    );
  }
}
