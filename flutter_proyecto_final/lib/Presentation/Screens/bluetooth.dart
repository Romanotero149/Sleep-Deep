import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bluetooth_serial/flutter_bluetooth_serial.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_proyecto_final/Presentation/providers.dart';



class BluetoothScreen extends ConsumerStatefulWidget {
  const BluetoothScreen({super.key});

  @override
  ConsumerState<BluetoothScreen> createState() => _BluetoothScreenState();
}

class _BluetoothScreenState extends ConsumerState<BluetoothScreen> {
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  final List<BluetoothDevice> _dispositivosDescubiertos = [];
  bool _buscando = false;

  StreamSubscription<BluetoothDiscoveryResult>? _discoveryStream;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initBluetooth();
    });
  }

  @override
  void dispose() {
    _discoveryStream?.cancel();
    super.dispose();
  }

  Future<void> _initBluetooth() async {
    bool permisosOk = await _checkBluetoothPermissions();
    if (!permisosOk) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permisos de Bluetooth no concedidos')),
      );
      return;
    }

    final bluetoothService = ref.read(bluetoothServiceProvider);
    await bluetoothService.enableBluetooth();
    final devices = await bluetoothService.getBondedDevices();
    setState(() {
      _devices = devices;
    });
  }

  Future<bool> _checkBluetoothPermissions() async {
    final statusScan = await Permission.bluetoothScan.status;
    final statusConnect = await Permission.bluetoothConnect.status;
    final statusLocation = await Permission.locationWhenInUse.status;

    if (!statusScan.isGranted) await Permission.bluetoothScan.request();
    if (!statusConnect.isGranted) await Permission.bluetoothConnect.request();
    if (!statusLocation.isGranted) await Permission.locationWhenInUse.request();

    return await Permission.bluetoothScan.isGranted &&
        await Permission.bluetoothConnect.isGranted &&
        await Permission.locationWhenInUse.isGranted;
  }

  void _connect() async {
    if (_selectedDevice == null) return;














    // Cancelar búsqueda si estaba activa
    if (_discoveryStream != null) {
      await _discoveryStream!.cancel();
      _discoveryStream = null;
      setState(() {
        _buscando = false;
      });
    }

    final bluetoothService = ref.read(bluetoothServiceProvider);

    if (bluetoothService.isConnected &&
        bluetoothService.connectedDevice?.address == _selectedDevice!.address) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Ya conectado a ${_selectedDevice!.name ?? _selectedDevice!.address}'),
          backgroundColor: Colors.green,




          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    bool conectado = await bluetoothService.connectToDevice(_selectedDevice!);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          conectado
              ? 'Conectado a ${_selectedDevice!.name ?? _selectedDevice!.address}'
              : 'No se pudo conectar',
        ),
        backgroundColor: conectado ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );

    if (conectado) {
      final now = DateTime.now();
      final data = {
        "horaReloj": {"h": now.hour, "m": now.minute, "s": now.second}
      };
      final json = jsonEncode(data);
      bluetoothService.sendData("$json\n");
      print("Hora enviada al ESP32: ${now.hour}:${now.minute}:${now.second}");
    }


    ref.read(bluetoothConectadoProvider.notifier).state = conectado;
  }

  Future<void> _buscarDispositivosDisponibles() async {
    setState(() {
      _buscando = true;
      _dispositivosDescubiertos.clear();
    });

    final bluetoothService = ref.read(bluetoothServiceProvider);

    _discoveryStream = bluetoothService.startDiscovery().listen((result) {
      final device = result.device;

      final yaListado = _devices.any((d) => d.address == device.address) ||
          _dispositivosDescubiertos.any((d) => d.address == device.address);

      if (!yaListado && device.name != null && device.name!.isNotEmpty) {
        setState(() {
          _dispositivosDescubiertos.add(device);
        });
      }
    });

    _discoveryStream!.onDone(() {
      setState(() {
        _buscando = false;
      });
      _discoveryStream = null;
    });

  }


  @override
  Widget build(BuildContext context) {
    final bluetoothService = ref.watch(bluetoothServiceProvider);
    final isConnected = bluetoothService.isConnected;

    // Combinar todos los dispositivos sin duplicados
    final todosLosDispositivos = [
      ..._devices,
      ..._dispositivosDescubiertos.where(
        (d) => !_devices.any((e) => e.address == d.address),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Conectar Bluetooth')),


      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Seleccioná un dispositivo emparejado:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                labelText: 'Dispositivo Bluetooth',
              ),
              // Si el selectedDevice no está en la lista, usar null
              value: todosLosDispositivos.any((d) => d.address == _selectedDevice?.address)
                  ? _selectedDevice?.address
                  : null,
              onChanged: (address) {
                setState(() {
                  _selectedDevice =
                      todosLosDispositivos.firstWhere((d) => d.address == address);
                });
              },
              items: todosLosDispositivos.map((device) {

                return DropdownMenuItem(
                  value: device.address,
                  child: Text(device.name ?? device.address),
                );
              }).toList(),
            ),

            if (_selectedDevice != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  isConnected ? 'Estado: Conectado' : 'Estado: Desconectado',
                  style: TextStyle(
                    color: isConnected ? Colors.green : Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            const SizedBox(height: 24),

            if (_selectedDevice != null)
              Card(
                color: Theme.of(context).cardColor,
                elevation: 3,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    width: 1,
                  ),
                ),
                child: ListTile(
                  leading: const Icon(Icons.bluetooth, color: Colors.blue),
                  title: Text(_selectedDevice!.name ?? 'Sin nombre'),
                  subtitle: Text(_selectedDevice!.address),
                ),
              ),

            const SizedBox(height: 24),

            // BOTÓN CONECTAR
            Consumer(
              builder: (context, ref, _) {
                final bluetoothService = ref.watch(bluetoothServiceProvider);
                return ElevatedButton.icon(
                  onPressed: bluetoothService.isConnecting ? null : _connect,
                  icon: bluetoothService.isConnecting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.link),
                  label: Text(
                    bluetoothService.isConnecting
                        ? 'Conectando...'
                        : (bluetoothService.isConnected ? 'Conectado' : 'Conectar'),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    textStyle: const TextStyle(fontSize: 18),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // BOTÓN BUSCAR
            ElevatedButton.icon(
              onPressed: _buscando ? null : _buscarDispositivosDisponibles,
              icon: const Icon(Icons.search),
              label: Text(_buscando ? "Buscando..." : "Buscar dispositivos disponibles"),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),

            if (_dispositivosDescubiertos.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Dispositivos disponibles:',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              ..._dispositivosDescubiertos.map((device) {
                return ListTile(
                  leading: const Icon(Icons.bluetooth_searching),
                  title: Text(device.name!),
                  subtitle: Text(device.address),
                  onTap: () {
                    setState(() {
                      _selectedDevice = device;
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Seleccionado: ${device.name ?? device.address}")),
                    );
                  },
                );
              }),
            ]
          ],
        ),
      ),
    );
  }
}

