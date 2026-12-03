import 'package:flutter/material.dart';

import '../services/analytics_service.dart';
import '../utils/app_theme.dart';

/// Dashboard de métricas de uso (solo Administrador).
///
/// Lee los eventos de la colección `analytics_events` de los últimos 7 días y
/// muestra los indicadores: eventos, usuarios activos, módulo más usado y el
/// desglose por módulo y por tipo de evento.
class MetricsView extends StatefulWidget {
  const MetricsView({super.key, this.service});

  /// Permite inyectar el servicio en pruebas.
  final AnalyticsService? service;

  @override
  State<MetricsView> createState() => _MetricsViewState();
}

class _MetricsViewState extends State<MetricsView> {
  late final AnalyticsService _service = widget.service ?? AnalyticsService();

  AnalyticsSummary _summary = AnalyticsSummary.empty;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await _service.summary();
      if (mounted) setState(() => _summary = s);
    } catch (_) {
      if (mounted) {
        setState(() => _error =
            'No se pudieron leer las métricas. Revisa tu conexión y que las '
            'reglas de Firestore estén publicadas.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Métricas'),
        actions: [
          IconButton(
            tooltip: 'Actualizar',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _ErrorBox(message: _error!, onRetry: _load)
              : RefreshIndicator(onRefresh: _load, child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    final s = _summary;
    final top = s.topModule;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Actividad de los últimos 7 días',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          s.lastEvent == null
              ? 'Todavía no hay eventos registrados.'
              : 'Último evento: ${_formatDate(s.lastEvent!)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                icon: Icons.bolt,
                label: 'Eventos',
                value: '${s.total}',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                icon: Icons.people_alt_outlined,
                label: 'Usuarios activos',
                value: '${s.activeUsers}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _StatCard(
          icon: Icons.local_fire_department_outlined,
          label: 'Módulo más usado',
          value: top == null ? '—' : _moduleLabel(top),
        ),
        const SizedBox(height: 24),
        _Section(
          title: 'Uso por módulo',
          child: s.byModule.isEmpty
              ? const _Empty(text: 'Sin datos todavía.')
              : Column(
                  children: [
                    for (final e in _sorted(s.byModule))
                      _BarRow(
                        label: _moduleLabel(e.key),
                        value: e.value,
                        percent: s.share(e.key),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        _Section(
          title: 'Eventos por tipo',
          child: s.byEvent.isEmpty
              ? const _Empty(text: 'Sin datos todavía.')
              : Column(
                  children: [
                    for (final e in _sorted(s.byEvent))
                      _BarRow(
                        label: _eventLabel(e.key),
                        value: e.value,
                        percent: s.total == 0 ? 0 : e.value * 100 / s.total,
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 24),
        Text(
          'Los eventos se registran en la colección analytics_events de '
          'Firestore con el UID, el módulo y la fecha del servidor.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  static List<MapEntry<String, int>> _sorted(Map<String, int> m) {
    final list = m.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  static String _moduleLabel(String key) {
    switch (key) {
      case 'products':
        return 'Productos';
      case 'catalog':
        return 'Catálogo API';
      case 'users':
        return 'Usuarios';
      case 'auth':
        return 'Sesión';
      case 'profile':
        return 'Perfil';
      default:
        return 'General';
    }
  }

  static String _eventLabel(String key) {
    switch (key) {
      case 'login':
        return 'Inicio de sesión';
      case 'logout':
        return 'Cierre de sesión';
      case 'register':
        return 'Registro';
      case 'product_created':
        return 'Producto creado';
      case 'product_updated':
        return 'Producto editado';
      case 'product_deleted':
        return 'Producto eliminado';
      case 'catalog_viewed':
        return 'Catálogo consultado';
      case 'api_call':
        return 'Llamada a la API';
      case 'role_changed':
        return 'Cambio de rol';
      default:
        return key;
    }
  }

  static String _formatDate(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} ${two(d.hour)}:${two(d.minute)}';
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(icon, size: 32, color: AppTheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: Theme.of(context).textTheme.titleMedium),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.value,
    required this.percent,
  });

  final String label;
  final int value;
  final double percent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(label)),
              Text('$value  ·  ${percent.toStringAsFixed(0)} %',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: Theme.of(context).textTheme.bodySmall);
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48, color: AppTheme.danger),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
