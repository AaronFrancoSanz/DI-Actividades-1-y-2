import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'detector_agitado.dart';

void main() => runApp(const NotasGestosApp());

class NotasGestosApp extends StatelessWidget {
  const NotasGestosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notas con gestos',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
      ),
      home: const PantallaNotas(),
    );
  }
}

class Nota {
  Nota(this.id, this.texto);
  final int id;
  final String texto;
}

/// Nota borrada junto con la posición que ocupaba.
class NotaBorrada {
  NotaBorrada(this.nota, this.posicion);
  final Nota nota;
  final int posicion;
}

class PantallaNotas extends StatefulWidget {
  const PantallaNotas({super.key});

  @override
  State<PantallaNotas> createState() => _PantallaNotasState();
}

class _PantallaNotasState extends State<PantallaNotas> {
  final _controlador = TextEditingController();
  final _notas = <Nota>[];
  final _borradas = <NotaBorrada>[]; // la última está al final
  final _detector = DetectorAgitado();

  StreamSubscription<UserAccelerometerEvent>? _suscripcion;
  bool _agitarActivo = false;
  int _siguienteId = 1;

  @override
  void initState() {
    super.initState();
    _activarGesto();
  }

  @override
  void dispose() {
    _desactivarGesto();
    _controlador.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- sensor

  void _activarGesto() {
    _suscripcion?.cancel();
    _suscripcion = userAccelerometerEventStream(
      samplingPeriod: SensorInterval.gameInterval,
    ).listen(
      (e) {
        if (_detector.procesar(e.x, e.y, e.z, DateTime.now())) {
          _recuperarAlAgitar();
        }
      },
      onError: (Object _) {
        _desactivarGesto();
        if (!mounted) return;
        setState(() => _agitarActivo = false);
        _mostrarMensaje('Este dispositivo no tiene acelerómetro');
      },
      cancelOnError: true,
    );
    _agitarActivo = true;
  }

  void _desactivarGesto() {
    _suscripcion?.cancel();
    _suscripcion = null;
  }

  void _cambiarGesto(bool activo) {
    setState(() {
      if (activo) {
        _activarGesto();
      } else {
        _desactivarGesto();
        _agitarActivo = false;
      }
    });
  }

  // ----------------------------------------------------------------- notas

  void _anadir() {
    final texto = _controlador.text.trim();
    if (texto.isEmpty) return;
    setState(() => _notas.add(Nota(_siguienteId++, texto)));
    _controlador.clear();
  }

  void _borrar(int indice) {
    final nota = _notas[indice];
    final borrada = NotaBorrada(nota, indice);
    setState(() {
      _notas.removeAt(indice);
      _borradas.add(borrada);
    });
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: const Text('Nota borrada'),
          action: SnackBarAction(
            label: 'Deshacer',
            onPressed: () => _restaurar(borrada),
          ),
        ),
      );
  }

  void _restaurar(NotaBorrada borrada) {
    if (!_borradas.remove(borrada)) return;
    setState(() {
      final pos = borrada.posicion.clamp(0, _notas.length);
      _notas.insert(pos, borrada.nota);
    });
  }

  void _recuperarAlAgitar() {
    if (!mounted || _borradas.isEmpty) return; // nada que deshacer
    _restaurar(_borradas.last);
    _mostrarMensaje('Nota recuperada al agitar');
  }

  void _mostrarMensaje(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  // ------------------------------------------------------------------ vista

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notas'),
        actions: [
          Tooltip(
            message: _agitarActivo
                ? 'Gesto de agitar activo: agita el móvil para recuperar la última nota borrada'
                : 'Gesto de agitar desactivado',
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Icon(
                _agitarActivo ? Icons.vibration : Icons.mobile_off,
                semanticLabel: _agitarActivo
                    ? 'Gesto de agitar activo'
                    : 'Gesto de agitar desactivado',
                color: _agitarActivo ? esquema.primary : esquema.outline,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Agitar para deshacer'),
            subtitle: const Text('Agita el móvil para recuperar la última nota borrada'),
            value: _agitarActivo,
            onChanged: _cambiarGesto,
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controlador,
                    decoration: const InputDecoration(
                      labelText: 'Nueva nota',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _anadir(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: 'Añadir nota',
                  icon: const Icon(Icons.add),
                  onPressed: _anadir,
                ),
              ],
            ),
          ),
          Expanded(
            child: _notas.isEmpty
                ? const Center(child: Text('No hay notas'))
                : ListView.builder(
                    itemCount: _notas.length,
                    itemBuilder: (context, i) {
                      final nota = _notas[i];
                      return Dismissible(
                        key: ValueKey(nota.id),
                        direction: DismissDirection.horizontal,
                        background: _fondoBorrado(Alignment.centerLeft),
                        secondaryBackground: _fondoBorrado(Alignment.centerRight),
                        onDismissed: (_) => _borrar(i),
                        child: ListTile(
                          title: Text(nota.texto),
                          trailing: IconButton(
                            tooltip: 'Borrar nota',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => _borrar(i),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _fondoBorrado(Alignment alineacion) {
    return Container(
      color: Theme.of(context).colorScheme.errorContainer,
      alignment: alineacion,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Icon(
        Icons.delete,
        color: Theme.of(context).colorScheme.onErrorContainer,
      ),
    );
  }
}
