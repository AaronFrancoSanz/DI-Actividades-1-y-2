import 'package:flutter_test/flutter_test.dart';
import 'package:voz_lista/command_parser.dart';

void main() {
  void expectCmd(String said, CommandType type, [String? item]) {
    final c = parseCommand(said);
    expect(c.type, type, reason: said);
    expect(c.item, item, reason: said);
  }

  test('añadir', () {
    expectCmd('Añade leche', CommandType.add, 'leche');
    expectCmd('añade la leche a la lista', CommandType.add, 'leche');
    expectCmd('pon dos kilos de naranjas', CommandType.add, 'dos kilos de naranjas');
    expectCmd('Añade melón.', CommandType.add, 'melón');
  });

  test('quitar y marcar', () {
    expectCmd('Quita el pan.', CommandType.remove, 'pan');
    expectCmd('elimina huevos de la lista', CommandType.remove, 'huevos');
    expectCmd('marca leche como comprada', CommandType.check, 'leche');
    expectCmd('desmarca el pan', CommandType.uncheck, 'pan');
  });

  test('otras órdenes', () {
    expectCmd('borra la lista', CommandType.clear);
    expectCmd('vacía la lista', CommandType.clear);
    expectCmd('lee la lista', CommandType.read);
    expectCmd('¿qué hay en la lista?', CommandType.read);
    expectCmd('¿cuántos hay?', CommandType.count);
    expectCmd('ayuda', CommandType.help);
    expectCmd('sí', CommandType.yes);
    expectCmd('no', CommandType.no);
    expectCmd('blablabla', CommandType.unknown);
  });
}
