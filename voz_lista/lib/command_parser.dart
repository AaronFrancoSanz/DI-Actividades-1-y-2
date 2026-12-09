/// Interpreta la frase que dice la persona y la convierte en una orden.
/// Es Dart puro (sin Flutter), así que se puede probar fácilmente.
library;

enum CommandType {
  add,
  remove,
  check,
  uncheck,
  read,
  count,
  clear,
  yes,
  no,
  help,
  unknown,
}

class Command {
  const Command(this.type, [this.item]);

  final CommandType type;

  /// Nombre del elemento al que afecta la orden (si lo hay).
  final String? item;
}

/// Pasa a minúsculas y quita las tildes. La «ñ» se conserva.
/// Cada carácter se cambia por otro, así que la longitud no varía y se
/// pueden usar las posiciones de la frase "plegada" sobre la original.
String fold(String s) => s
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ü', 'u');

final _clear = RegExp(
  r'^\W*(borra|borrar|vacia|vaciar|elimina|eliminar|quita|quitar|limpia|limpiar)'
  r'\s+(toda\s+la\s+lista|la\s+lista|todo|todos)\W*$',
);
final _yes = RegExp(r'^\W*(si|vale|claro|de acuerdo|correcto|confirmo|adelante)\W*$');
final _no = RegExp(r'^\W*(no|cancela|cancelar|mejor no)\W*$');
final _add = RegExp(
  r'^\W*(a[ñn]ade|a[ñn]adir|agrega|agregar|pon|poner|apunta|apuntar|mete|meter|incluye|incluir)'
  r'\s+(.+?)(\s+(a|en)\s+la\s+lista)?\W*$',
);
final _remove = RegExp(
  r'^\W*(quita|quitar|elimina|eliminar|borra|borrar|saca|sacar|retira|retirar)'
  r'\s+(.+?)(\s+de\s+la\s+lista)?\W*$',
);
final _uncheck = RegExp(
  r'^\W*(desmarca|desmarcar|destacha|destachar|no he comprado)\s+(.+?)\W*$',
);
final _check = RegExp(
  r'^\W*(marca|marcar|tacha|tachar|he comprado|ya he comprado|ya tengo|comprado)'
  r'\s+(.+?)(\s+como\s+(comprad[oa]s?|hech[oa]s?))?\W*$',
);
final _count = RegExp(r'\b(cuantos|cuantas)\b|\bnumero de (elementos|productos|cosas)\b');
final _read = RegExp(
  r'^\W*(lee|leer|leeme|dime|repite|repetir|muestra|mostrar|que hay|que tengo|que falta|que llevo)\b',
);
final _help = RegExp(r'\b(ayuda|ayudame|que puedo decir|que puedes hacer|como funciona)\b');
final _article = RegExp(r'^(el|la|los|las|un|una|unos|unas)\s+(.+)$');

/// Recorta el grupo [g] de la frase original (conserva tildes y mayúsculas)
/// y le quita el artículo inicial: «la leche» -> «leche».
String _item(Match m, int g, String original, String folded) {
  var start = m.start(g);
  final end = m.end(g);
  final part = folded.substring(start, end);
  final art = _article.firstMatch(part);
  if (art != null) start += art.start(2);
  return original.substring(start, end).trim();
}

Command parseCommand(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return const Command(CommandType.unknown);
  final f = fold(text);

  if (_clear.hasMatch(f)) return const Command(CommandType.clear);
  if (_yes.hasMatch(f)) return const Command(CommandType.yes);
  if (_no.hasMatch(f)) return const Command(CommandType.no);

  var m = _add.firstMatch(f);
  if (m != null) return Command(CommandType.add, _item(m, 2, text, f));

  m = _remove.firstMatch(f);
  if (m != null) return Command(CommandType.remove, _item(m, 2, text, f));

  m = _uncheck.firstMatch(f);
  if (m != null) return Command(CommandType.uncheck, _item(m, 2, text, f));

  m = _check.firstMatch(f);
  if (m != null) return Command(CommandType.check, _item(m, 2, text, f));

  if (_count.hasMatch(f)) return const Command(CommandType.count);
  if (_read.hasMatch(f)) return const Command(CommandType.read);
  if (_help.hasMatch(f)) return const Command(CommandType.help);

  return const Command(CommandType.unknown);
}
