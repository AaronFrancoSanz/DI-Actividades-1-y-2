import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'command_parser.dart';

class Item {
  Item(this.name, {this.done = false});

  String name;
  bool done;

  Map<String, dynamic> toJson() => {'name': name, 'done': done};

  factory Item.fromJson(Map<String, dynamic> json) =>
      Item(json['name'] as String, done: json['done'] as bool? ?? false);
}

/// La lista y todas sus operaciones.
///
/// Tanto la voz como los botones llaman a estos mismos métodos, así que
/// hacen exactamente lo mismo. Cada método devuelve la frase con la que la
/// app responde (se muestra en pantalla y se dice en voz alta).
class ShoppingList extends ChangeNotifier {
  static const _storageKey = 'voz_lista_items';

  final List<Item> _items = [];

  List<Item> get items => List.unmodifiable(_items);
  bool get isEmpty => _items.isEmpty;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final data = jsonDecode(raw) as List<dynamic>;
      _items
        ..clear()
        ..addAll(data.map((e) => Item.fromJson(e as Map<String, dynamic>)));
      notifyListeners();
    } catch (_) {
      // Si no se puede leer lo guardado, se empieza con la lista vacía.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(_items.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Guardar es un extra: si falla, la app sigue funcionando.
    }
  }

  void _changed() {
    notifyListeners();
    _save();
  }

  Item? _find(String name) {
    final target = fold(name.trim());
    if (target.isEmpty) return null;
    for (final it in _items) {
      if (fold(it.name) == target) return it;
    }
    for (final it in _items) {
      if (fold(it.name).contains(target)) return it;
    }
    return null;
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  String _join(List<String> parts) {
    if (parts.length <= 1) return parts.join();
    return '${parts.sublist(0, parts.length - 1).join(', ')} y ${parts.last}';
  }

  String add(String name) {
    final clean = name.trim();
    if (clean.isEmpty) return 'No he entendido qué quieres añadir.';
    final existing = _find(clean);
    if (existing != null && fold(existing.name) == fold(clean)) {
      return 'Ya tienes ${existing.name.toLowerCase()} en la lista.';
    }
    _items.add(Item(_capitalize(clean)));
    _changed();
    return 'Hecho. He añadido ${clean.toLowerCase()}.';
  }

  String remove(String name) {
    final it = _find(name);
    if (it == null) return 'No encuentro ${name.toLowerCase()} en la lista.';
    _items.remove(it);
    _changed();
    return 'Hecho. He quitado ${it.name.toLowerCase()}.';
  }

  String setDone(String name, bool done) {
    final it = _find(name);
    if (it == null) return 'No encuentro ${name.toLowerCase()} en la lista.';
    it.done = done;
    _changed();
    return done
        ? 'Hecho. He marcado ${it.name.toLowerCase()} como comprado.'
        : 'Hecho. He vuelto a poner ${it.name.toLowerCase()} como pendiente.';
  }

  String readAloud() {
    if (_items.isEmpty) return 'La lista está vacía.';
    final pending = _items.where((e) => !e.done).map((e) => e.name).toList();
    final done = _items.length - pending.length;
    final buf = StringBuffer();
    if (pending.isEmpty) {
      buf.write('Ya has comprado todo.');
    } else {
      buf.write(
        pending.length == 1
            ? 'Falta 1 cosa: ${pending.first}.'
            : 'Faltan ${pending.length} cosas: ${_join(pending)}.',
      );
    }
    if (done > 0 && pending.isNotEmpty) {
      buf.write(done == 1 ? ' Ya has marcado 1.' : ' Ya has marcado $done.');
    }
    return buf.toString();
  }

  String count() {
    final total = _items.length;
    final pending = _items.where((e) => !e.done).length;
    if (total == 0) return 'La lista está vacía.';
    return 'Hay $total en la lista y faltan $pending por comprar.';
  }

  String clear() {
    if (_items.isEmpty) return 'La lista ya estaba vacía.';
    _items.clear();
    _changed();
    return 'Hecho. He vaciado la lista.';
  }

  static const helpText =
      'Puedes decir: añade leche, quita pan, marca leche, lee la lista, '
      'cuántos hay, o vacía la lista. También puedes usar los botones.';
}

/// Ejecuta una orden y devuelve la respuesta hablada.
/// (La orden «vaciar» y sus confirmaciones se gestionan en la pantalla.)
String execute(ShoppingList list, Command cmd) {
  switch (cmd.type) {
    case CommandType.add:
      return list.add(cmd.item ?? '');
    case CommandType.remove:
      return list.remove(cmd.item ?? '');
    case CommandType.check:
      return list.setDone(cmd.item ?? '', true);
    case CommandType.uncheck:
      return list.setDone(cmd.item ?? '', false);
    case CommandType.read:
      return list.readAloud();
    case CommandType.count:
      return list.count();
    case CommandType.clear:
      return list.clear();
    case CommandType.help:
      return ShoppingList.helpText;
    case CommandType.yes:
    case CommandType.no:
    case CommandType.unknown:
      return 'No te he entendido. Prueba con «añade leche» o di «ayuda».';
  }
}
