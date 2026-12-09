import 'dart:math';

/// Detecta sacudidas a partir de lecturas del acelerómetro.
///
/// Dart puro: no depende de Flutter ni del reloj del sistema. El instante
/// se recibe como parámetro para poder probar la pausa sin esperar.
class DetectorAgitado {
  DetectorAgitado({
    this.umbral = 15,
    this.pausa = const Duration(seconds: 1),
  });

  /// Aceleración mínima (m/s²) para considerar que hay una sacudida.
  final double umbral;

  /// Tiempo durante el que se ignoran lecturas tras detectar una sacudida.
  final Duration pausa;

  DateTime? _ultimaSacudida;

  /// Procesa una lectura. Devuelve `true` si es una sacudida nueva.
  bool procesar(double x, double y, double z, DateTime instante) {
    final ultima = _ultimaSacudida;
    if (ultima != null && instante.difference(ultima) < pausa) {
      return false; // Dentro de la pausa: el mismo gesto no cuenta dos veces.
    }
    final modulo = sqrt(x * x + y * y + z * z);
    if (modulo > umbral) {
      _ultimaSacudida = instante;
      return true;
    }
    return false;
  }
}
