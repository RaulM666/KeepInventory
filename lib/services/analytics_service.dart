import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Resumen de la actividad registrada en los últimos días.
class AnalyticsSummary {
  const AnalyticsSummary({
    required this.total,
    required this.activeUsers,
    required this.byModule,
    required this.byEvent,
    this.lastEvent,
  });

  /// Total de eventos registrados en la ventana consultada.
  final int total;

  /// Usuarios distintos (UID) que generaron al menos un evento.
  final int activeUsers;

  /// Conteo de eventos por módulo (products, catalog, users, auth...).
  final Map<String, int> byModule;

  /// Conteo de eventos por tipo (login, product_created...).
  final Map<String, int> byEvent;

  /// Fecha del evento más reciente.
  final DateTime? lastEvent;

  static const empty = AnalyticsSummary(
    total: 0,
    activeUsers: 0,
    byModule: {},
    byEvent: {},
  );

  /// Módulo con más eventos, o null si todavía no hay datos.
  String? get topModule {
    if (byModule.isEmpty) return null;
    return byModule.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  /// Porcentaje de un módulo sobre el total (0 si no hay eventos).
  double share(String module) {
    if (total == 0) return 0;
    return (byModule[module] ?? 0) * 100 / total;
  }
}

/// Analítica propia sobre Cloud Firestore (colección `analytics_events`).
///
/// Cada acción relevante se guarda como un documento con el UID, el tipo de
/// evento, el módulo y la fecha del servidor. Registrar un evento nunca debe
/// romper la operación del usuario: todos los errores se ignoran a propósito.
class AnalyticsService {
  AnalyticsService({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('analytics_events');

  /// Registra un evento. No lanza excepciones.
  Future<void> log(
    String event, {
    String module = 'general',
    Map<String, dynamic>? data,
  }) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return; // sin sesión no hay a quién atribuir el evento
      await _events.add({
        'uid': uid,
        'event': event,
        'module': module,
        'data': data ?? const <String, dynamic>{},
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // La analítica es secundaria: si falla, la app sigue funcionando.
    }
  }

  /// Lee los eventos de los últimos [days] días y calcula los indicadores.
  Future<AnalyticsSummary> summary({int days = 7, int limit = 500}) async {
    final cutoff = DateTime.now().subtract(Duration(days: days));
    final snap = await _events
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(cutoff))
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get()
        .timeout(const Duration(seconds: 8));

    final uids = <String>{};
    final byModule = <String, int>{};
    final byEvent = <String, int>{};
    DateTime? last;

    for (final doc in snap.docs) {
      final d = doc.data();
      final uid = d['uid'] as String?;
      if (uid != null) uids.add(uid);

      final module = (d['module'] as String?) ?? 'general';
      byModule[module] = (byModule[module] ?? 0) + 1;

      final event = (d['event'] as String?) ?? 'desconocido';
      byEvent[event] = (byEvent[event] ?? 0) + 1;

      final created = d['createdAt'];
      if (created is Timestamp) {
        final dt = created.toDate();
        if (last == null || dt.isAfter(last)) last = dt;
      }
    }

    return AnalyticsSummary(
      total: snap.docs.length,
      activeUsers: uids.length,
      byModule: byModule,
      byEvent: byEvent,
      lastEvent: last,
    );
  }
}
