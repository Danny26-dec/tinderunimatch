String laPazTime(dynamic value) {
  if (value is String) {
    final parsed = DateTime.tryParse(value);
    if (parsed != null) {
      return laPazTime({'seconds': parsed.millisecondsSinceEpoch ~/ 1000});
    }
  }
  if (value is! Map) return 'Fecha no disponible';
  final seconds = value['_seconds'] ?? value['seconds'];
  if (seconds is! num) return 'Fecha no disponible';
  final d = DateTime.fromMillisecondsSinceEpoch(
    (seconds * 1000).toInt(),
    isUtc: true,
  ).subtract(const Duration(hours: 4));
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${d.day} de ${months[d.month - 1]} de ${d.year}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} · America/La_Paz';
}
