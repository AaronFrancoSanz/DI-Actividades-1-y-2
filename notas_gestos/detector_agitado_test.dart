import 'package:flutter_test/flutter_test.dart';
import 'package:notas_gestos/detector_agitado.dart';

void main() {
  final t0 = DateTime(2026, 12, 6, 12, 0, 0);

  group('DetectorAgitado', () {
    test('en reposo no detecta sacudida', () {
      final d = DetectorAgitado();
      expect(d.procesar(0.1, 0.2, 0.1, t0), isFalse);
    });

    test('una aceleración por encima del umbral es una sacudida', () {
      final d = DetectorAgitado();
      expect(d.procesar(12, 12, 5, t0), isTrue); // módulo ≈ 17,7
    });

    test('el umbral es estricto: igual al umbral no cuenta', () {
      final d = DetectorAgitado(umbral: 10);
      expect(d.procesar(10, 0, 0, t0), isFalse);
    });

    test('una segunda sacudida dentro de la pausa se ignora', () {
      final d = DetectorAgitado();
      expect(d.procesar(20, 0, 0, t0), isTrue);
      expect(
        d.procesar(20, 0, 0, t0 + const Duration(milliseconds: 500)),
        isFalse,
      );
    });

    test('una sacudida pasada la pausa vuelve a detectarse', () {
      final d = DetectorAgitado();
      expect(d.procesar(20, 0, 0, t0), isTrue);
      expect(
        d.procesar(20, 0, 0, t0 + const Duration(milliseconds: 1500)),
        isTrue,
      );
    });

    test('umbral y pausa personalizados', () {
      final d = DetectorAgitado(
        umbral: 25,
        pausa: const Duration(milliseconds: 200),
      );
      expect(d.procesar(20, 0, 0, t0), isFalse);
      expect(d.procesar(30, 0, 0, t0), isTrue);
      expect(
        d.procesar(30, 0, 0, t0 + const Duration(milliseconds: 300)),
        isTrue,
      );
    });
  });
}
