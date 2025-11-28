import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_proyecto_final/Presentation/providers.dart';


class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _iniciarChequeoAutomatico();
  }

  void _iniciarChequeoAutomatico() {
    _timer = Timer.periodic(const Duration(seconds: 60), (timer) async {
      final ahora = DateTime.now();
      final alarmas = ref.read(alarmasProvider);
      final notifier = ref.read(alarmasProvider.notifier);

      for (final alarma in alarmas) {
        if (!alarma.activa) continue;

        final horaAlarma = DateTime(
          ahora.year,
          ahora.month,
          ahora.day,
          alarma.hora.hour,
          alarma.hora.minute,
        );

        // Si la hora ya pasó, la desactiva en Firebase y localmente
        if (horaAlarma.isBefore(ahora)) {
          await notifier.updateAlarma(alarma.copyWith(activa: false));
        }
      }
    });
  }



  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alarmas = ref.watch(alarmasProvider);
    final seleccionadas = ref.watch(alarmaParaBorrarProvider);

    bool isSelected(alarma) =>
        seleccionadas.any((a) => a.id == alarma.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarmas'),
        actions: [
          Consumer(
            builder: (context, ref, _) {
              final bluetoothService = ref.watch(bluetoothServiceProvider);
              final color =
                  bluetoothService.isConnected ? Colors.green : Colors.red;
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: const Color.fromARGB(255, 95, 95, 95),
                        width: 1.5),
                  ),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              ref.read(alarmaSeleccionadaProvider.notifier).state = null;
              ref.read(indexSeleccionadoProvider.notifier).state = null;
              ref.read(patronVibracionProvider.notifier).state = "Media";
              ref.read(patronLuzProvider.notifier).state = "Constante";
              ref.read(alarmaParaBorrarProvider.notifier).state = [];
              ref.read(colorLuzProvider.notifier).state = Colors.white;
              context.push('/editar');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView.builder(
          itemCount: alarmas.length,
          itemBuilder: (context, index) {
            final alarma = alarmas[index];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                isThreeLine: true,
                minLeadingWidth: 105,
                leading: seleccionadas.isNotEmpty
                    ? Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey),
                                color: isSelected(alarma)
                                    ? Colors.green
                                    : Colors.transparent,
                              ),
                              child: isSelected(alarma)
                                  ? const Icon(Icons.check,
                                      size: 16, color: Colors.white)
                                  : null,
                            ),
                          ),
                          SizedBox(
                            width: 105,
                            child: Center(
                              child: Text(
                                alarma.hora.format(context),
                                style: const TextStyle(fontSize: 32),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                        ],
                      )
                    : SizedBox(
                        width: 105, // o más si hace falta
                        child: Center(
                          child: FittedBox( // 🔹 ajusta el tamaño automáticamente al espacio
                            fit: BoxFit.scaleDown,
                            child: Text(
                              alarma.hora.format(context),
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),

                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alarma.activa ? 'Activa' : 'Desactivada',
                      style: const TextStyle(fontSize: 14),
                    ),

                    const SizedBox(height: 2),

                    Row(
                      children: [
                        Text(
                          'Luz: ${alarma.luz ? (alarma.patronLuz ?? 'Ninguna') : 'Desactivada'}',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        if (alarma.luz)
                          Container(
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              color: alarma.colorLuz,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.grey, width: 1),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: 2),

                    // Vibración
                    Text(
                      'Vibración: ${alarma.vibracion ? (alarma.patronVibracion ?? 'Ninguna') : 'Desactivada'}',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),

                trailing: seleccionadas.isEmpty
                    ? Switch(
                        value: alarma.activa,
                        onChanged: (val) async {
                          final bluetoothService =
                              ref.read(bluetoothServiceProvider);

                          if (!bluetoothService.isConnected) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Conectate a tu Deep Sleep para Activar/Desactivar'),
                                backgroundColor: Colors.deepPurpleAccent,
                                duration: Duration(seconds: 1),
                              ),
                            );
                            return;
                          }

                          final notifier = ref.read(alarmasProvider.notifier);
                          final nuevaAlarma = alarma.copyWith(activa: val);
                          await notifier.updateAlarma(nuevaAlarma);

                          if (bluetoothService.isConnected) {
                            final todasLasAlarmas = ref.read(alarmasProvider)
                                .where((a) => a.activa)
                                .map((a) => {
                                      "hora": a.hora.format(context),
                                      "luz": a.luz ? (a.patronLuz ?? 'Ninguna') : 'Desactivada',
                                      "vibracion": a.vibracion
                                          ? (a.patronVibracion ?? 'Ninguna')
                                          : 'Desactivada',
                                      "activa": a.activa,
                                      "color": {
                                        "r": a.colorLuz.red,
                                        "g": a.colorLuz.green,
                                        "b": a.colorLuz.blue,
                                      },
                                    })
                                .toList();

                            final json = jsonEncode({"alarmas": todasLasAlarmas});
                            bluetoothService.sendData("$json\n");
                          }
                        },
                      )
                    : null,
                onTap: () {
                  final seleccionadas = ref.read(alarmaParaBorrarProvider);
                  if (seleccionadas.isNotEmpty) {
                    final yaSeleccionada =
                        seleccionadas.any((a) => a.id == alarma.id);
                    if (yaSeleccionada) {
                      ref.read(alarmaParaBorrarProvider.notifier).state =
                          List.from(seleccionadas)
                            ..removeWhere((a) => a.id == alarma.id);
                    } else {
                      ref.read(alarmaParaBorrarProvider.notifier).state =
                          List.from(seleccionadas)..add(alarma);
                    }
                  } else {
                    ref.read(alarmaSeleccionadaProvider.notifier).state = alarma;
                    ref.read(indexSeleccionadoProvider.notifier).state = index;
                    ref.read(patronVibracionProvider.notifier).state =
                        alarma.patronVibracion ?? "Media";
                    ref.read(patronLuzProvider.notifier).state =
                        alarma.patronLuz ?? "Constante";
                    ref.read(colorLuzProvider.notifier).state = alarma.colorLuz;
                    context.push('/editar');
                  }
                },
                onLongPress: () {
                  ref.read(alarmaParaBorrarProvider.notifier).state = [alarma];
                },
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: seleccionadas.isNotEmpty
          ? Padding(
              padding: const EdgeInsets.all(12.0),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.cancel),
                        label: const Text('Cancelar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).scaffoldBackgroundColor,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () {
                          ref.read(alarmaParaBorrarProvider.notifier).state = [];
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.delete),
                        label: const Text('Eliminar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              Theme.of(context).scaffoldBackgroundColor,
                          foregroundColor: Colors.red,
                          minimumSize: const Size.fromHeight(50),
                        ),
                        onPressed: () async {
                          final seleccionadas =
                              ref.read(alarmaParaBorrarProvider);
                          final notifier = ref.read(alarmasProvider.notifier);

                          for (var a in seleccionadas) {
                            await notifier.deleteAlarma(a);
                          }

                          ref.read(alarmaParaBorrarProvider.notifier).state = [];
                        },
                      ),
                    ),
                  ],
                ),
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(12.0),
              child: SafeArea(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.bluetooth),
                  label: const Text('Conectar Bluetooth'),
                  onPressed: () {
                    context.push('/bluetooth');
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ),
            ),
    );
  }
}



