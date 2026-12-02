import 'package:flutter/material.dart';
import '../../data/user_preferences.dart';

class SettingsScreen extends StatefulWidget {
  final UserPreferences preferences;
  final VoidCallback onChanged;

  const SettingsScreen({
    super.key,
    required this.preferences,
    required this.onChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _ageCtrl;
  late final TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    final p = widget.preferences;
    _nameCtrl = TextEditingController(text: p.name);
    _emailCtrl = TextEditingController(text: p.email);
    _ageCtrl = TextEditingController(text: p.age);
    _bioCtrl = TextEditingController(text: p.bio);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _ageCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _saveBasicData() {
    if (_formKey.currentState!.validate()) {
      final p = widget.preferences;
      p.name = _nameCtrl.text.trim();
      p.email = _emailCtrl.text.trim();
      p.age = _ageCtrl.text.trim();
      p.bio = _bioCtrl.text.trim();
      widget.onChanged();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Datos guardados correctamente'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final p = widget.preferences;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración'),
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Sección 1: Datos Básicos ─────────────────────────
            _SectionHeader(title: 'Datos Básicos', icon: Icons.person_outline),
            const SizedBox(height: 16),

            TextFormField(
              controller: _nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nombre completo *',
                hintText: 'Ej: Juan García',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'El nombre es obligatorio';
                }
                if (v.trim().length < 3) return 'Mínimo 3 caracteres';
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Correo electrónico *',
                hintText: 'Ej: usuario@correo.com',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'El correo es obligatorio';
                }
                final reg = RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,}$');
                if (!reg.hasMatch(v.trim())) return 'Ingresa un correo válido';
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _ageCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Edad *',
                hintText: 'Ej: 25',
                prefixIcon: Icon(Icons.cake_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'La edad es obligatoria';
                }
                final age = int.tryParse(v.trim());
                if (age == null) return 'Ingresa un número válido';
                if (age < 18 || age > 100) {
                  return 'Edad debe ser entre 18 y 100';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            TextFormField(
              controller: _bioCtrl,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                labelText: 'Biografía',
                hintText: 'Cuéntanos algo sobre ti...',
                prefixIcon: Icon(Icons.info_outline),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _saveBasicData,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Guardar datos básicos'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),

            // ── Sección 2: Preferencias Visuales ─────────────────
            _SectionHeader(
              title: 'Preferencias Visuales',
              icon: Icons.palette_outlined,
            ),
            const SizedBox(height: 16),

            Text('Tema de la aplicación', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),

            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: RadioGroup<String>(
                groupValue: p.theme,
                onChanged: (v) {
                  if (v != null) {
                    setState(() {
                      p.theme = v;
                      widget.onChanged();
                    });
                  }
                },
                child: Column(
                  children: [
                    _ThemeRadioTile(
                      value: 'claro',
                      icon: Icons.light_mode_outlined,
                      label: 'Claro',
                      subtitle: 'Fondo blanco, texto oscuro',
                    ),
                    Divider(height: 1, indent: 56, color: cs.outlineVariant),
                    _ThemeRadioTile(
                      value: 'oscuro',
                      icon: Icons.dark_mode_outlined,
                      label: 'Oscuro',
                      subtitle: 'Fondo oscuro, texto claro',
                    ),
                    Divider(height: 1, indent: 56, color: cs.outlineVariant),
                    _ThemeRadioTile(
                      value: 'sistema',
                      icon: Icons.brightness_auto_outlined,
                      label: 'Sistema',
                      subtitle: 'Sigue la configuración del dispositivo',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            Text('Color principal', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              initialValue: p.primaryColor,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.color_lens_outlined),
                labelText: 'Selecciona un color',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'azul',
                  child: Row(
                    children: [
                      Icon(Icons.circle, color: Colors.blue, size: 18),
                      SizedBox(width: 10),
                      Text('Azul'),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: 'verde',
                  child: Row(
                    children: [
                      Icon(Icons.circle, color: Colors.green, size: 18),
                      SizedBox(width: 10),
                      Text('Verde'),
                    ],
                  ),
                ),
                DropdownMenuItem(
                  value: 'naranja',
                  child: Row(
                    children: [
                      Icon(Icons.circle, color: Colors.orange, size: 18),
                      SizedBox(width: 10),
                      Text('Naranja'),
                    ],
                  ),
                ),
              ],
              onChanged: (v) {
                if (v != null) {
                  setState(() {
                    p.primaryColor = v;
                    widget.onChanged();
                  });
                }
              },
            ),

            const SizedBox(height: 32),
            const Divider(),
            const SizedBox(height: 16),

            // ── Sección 3: Preferencias de Notificación ──────────
            _SectionHeader(
              title: 'Preferencias de Notificación',
              icon: Icons.notifications_outlined,
            ),
            const SizedBox(height: 16),

            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: cs.outlineVariant),
              ),
              child: SwitchListTile(
                value: p.notificationsEnabled,
                onChanged: (v) {
                  setState(() {
                    p.notificationsEnabled = v;
                    widget.onChanged();
                  });
                },
                secondary: Icon(
                  p.notificationsEnabled
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_off_outlined,
                  color: p.notificationsEnabled
                      ? cs.primary
                      : cs.onSurfaceVariant,
                ),
                title: Text(
                  'Notificaciones generales',
                  style: theme.textTheme.titleMedium,
                ),
                subtitle: Text(
                  p.notificationsEnabled
                      ? 'Recibirás notificaciones de la app'
                      : 'No recibirás ninguna notificación',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),

            if (p.notificationsEnabled) ...[
              const SizedBox(height: 16),
              Text('Tipos de notificación', style: theme.textTheme.titleMedium),
              const SizedBox(height: 10),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: cs.outlineVariant),
                ),
                child: Column(
                  children: [
                    CheckboxListTile(
                      value: p.promotions,
                      onChanged: (v) {
                        setState(() {
                          p.promotions = v!;
                          widget.onChanged();
                        });
                      },
                      secondary: const Icon(Icons.local_offer_outlined),
                      title: const Text('Promociones'),
                      subtitle: const Text('Ofertas y descuentos especiales'),
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: cs.outlineVariant,
                    ),
                    CheckboxListTile(
                      value: p.reminders,
                      onChanged: (v) {
                        setState(() {
                          p.reminders = v!;
                          widget.onChanged();
                        });
                      },
                      secondary: const Icon(Icons.alarm_outlined),
                      title: const Text('Recordatorios'),
                      subtitle: const Text('Actividades y tareas pendientes'),
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: cs.outlineVariant,
                    ),
                    CheckboxListTile(
                      value: p.criticalAlerts,
                      onChanged: (v) {
                        setState(() {
                          p.criticalAlerts = v!;
                          widget.onChanged();
                        });
                      },
                      secondary: const Icon(Icons.warning_amber_outlined),
                      title: const Text('Alertas críticas'),
                      subtitle: const Text(
                        'Notificaciones de seguridad importantes',
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

// ─── Helpers ─────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: cs.onPrimaryContainer),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _ThemeRadioTile extends StatelessWidget {
  final String value;
  final IconData icon;
  final String label;
  final String subtitle;

  const _ThemeRadioTile({
    required this.value,
    required this.icon,
    required this.label,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return RadioListTile<String>(
      value: value,
      secondary: Icon(icon),
      title: Text(label),
      subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
