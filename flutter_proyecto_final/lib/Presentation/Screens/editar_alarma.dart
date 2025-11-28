import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_proyecto_final/Entities/alarm.dart';
import 'package:flutter_proyecto_final/Presentation/providers.dart';


class EditarAlarma extends ConsumerStatefulWidget {
  const EditarAlarma({super.key});

  @override
  ConsumerState<EditarAlarma> createState() => _EditarAlarmaState();
}


class _EditarAlarmaState extends ConsumerState<EditarAlarma> {
  late DateTime selectedTime;
  bool vibracion = false;
  bool luz = false;
  String? patronVibracion;
  String? patronLuz;



 @override
  void initState() {
    super.initState();
    final alarma = ref.read(alarmaSeleccionadaProvider);
    if (alarma != null) {
      selectedTime = DateTime(0, 0, 0, alarma.hora.hour, alarma.hora.minute);
      vibracion = alarma.vibracion;
      luz = alarma.luz;
    } else {
      selectedTime = DateTime.now();
      vibracion = true;
      luz = true;
    }
  }



  void guardar() async {
    final now = DateTime.now();
    final alarmaHora = TimeOfDay(hour: selectedTime.hour, minute: selectedTime.minute);

    DateTime fechaProgramada = DateTime(
      now.year,
      now.month,
      now.day,
      alarmaHora.hour,
      alarmaHora.minute,
    );

    if (fechaProgramada.isBefore(now)) {
      fechaProgramada = fechaProgramada.add(const Duration(days: 1));
    }

    final nuevaAlarma = Alarma(
      hora: alarmaHora,
      diasRepeticion: [],
      vibracion: vibracion,
      luz: luz,
      patronVibracion: ref.read(patronVibracionProvider),
      patronLuz: ref.read(patronLuzProvider),
      colorLuz: ref.read(colorLuzProvider),
      activa: false,
      fechaProgramada: fechaProgramada,
      id: ref.read(indexSeleccionadoProvider) != null 
          ? ref.read(alarmasProvider)[ref.read(indexSeleccionadoProvider)!].id
          : null,
    );

    final notifier = ref.read(alarmasProvider.notifier);
    final index = ref.read(indexSeleccionadoProvider);

    if (index != null) {
      await notifier.updateAlarma(nuevaAlarma);
    } else {
      await notifier.addAlarma(nuevaAlarma);
    }

    ref.read(alarmaSeleccionadaProvider.notifier).state = null;
    ref.read(indexSeleccionadoProvider.notifier).state = null;

    context.go('/home');
  }







  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar Alarma'),
        backgroundColor:Theme.of(context).scaffoldBackgroundColor ,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
            // Hora
             SizedBox(
              height: 250,
              child: Transform.scale(
                scale: 1.25,
                child: CupertinoDatePicker(
                  backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                  mode: CupertinoDatePickerMode.time,
                  initialDateTime: selectedTime,
                  use24hFormat: true,
                  onDateTimeChanged: (DateTime newTime) {
                    setState(() {
                      selectedTime = newTime;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height:20),

            // Vibración
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: InkWell(
                  onTap: () => context.push('/vibracion'),
                  borderRadius: BorderRadius.circular(8),
                  highlightColor: Colors.grey.withOpacity(0.25),
                  splashColor: Colors.transparent,
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Vibración',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                            Switch(
                              value: vibracion,
                              onChanged: (bool val) {
                                setState(() {
                                  vibracion = val;
                                });
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 4),

                        Text(
                          vibracion
                              ? ref.watch(
                                  patronVibracionProvider.select((value) => value ?? ""),
                                )
                              : "Desactivada",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9B30FF),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),



            // Luz
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Material(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: InkWell(
                  onTap: () => context.push('/luz'),
                  borderRadius: BorderRadius.circular(8),
                  highlightColor: Colors.grey.withOpacity(0.25),
                  splashColor: Colors.transparent,
                  child: Ink(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: Colors.grey.shade400),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Luz',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                            Switch(
                              value: luz,
                              onChanged: (bool val) {
                                setState(() {
                                  luz = val;
                                });
                              },
                            ),
                          ],
                        ),

                        const SizedBox(height: 4),

                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                luz
                                    ? ref.watch(patronLuzProvider)
                                    : "Desactivada",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF9B30FF),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),

                            const SizedBox(width: 15),

                            const Text(
                              "Color:",
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF9B30FF),
                                fontWeight: FontWeight.w600,
                              ),
                            ),

                            const SizedBox(width: 6),

                            Container(
                              width: 16,
                              height: 16,
                              decoration: BoxDecoration(
                                color: ref.watch(colorLuzProvider),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.grey, width: 1),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),


          const Spacer(), // Empuja el botón hacia abajo

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                guardar();
              },
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              child: const Text(
                'Guardar',
                style: TextStyle(
                  fontSize: 20, 
                ),
              ),
           ),
           ),
        ],
        ),
      ),
      ),
    );
  }
}