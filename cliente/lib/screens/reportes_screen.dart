// lib/screens/reportes_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/movimiento_provider.dart';
import '../models/movimiento.dart';

class ReportesScreen extends StatefulWidget {
  const ReportesScreen({super.key});

  @override
  State<ReportesScreen> createState() => _ReportesScreenState();
}

class _ReportesScreenState extends State<ReportesScreen> {
  String _filtroTipo = 'todos';
  DateTime? _fechaInicio;
  DateTime? _fechaFin;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Reportes',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Historial completo de movimientos',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            
            // Filtros
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    DropdownButtonFormField<String>(
                      value: _filtroTipo,
                      decoration: const InputDecoration(
                        labelText: 'Tipo de movimiento',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'todos', child: Text('Todos')),
                        DropdownMenuItem(value: 'venta', child: Text('Ventas')),
                        DropdownMenuItem(value: 'ajuste', child: Text('Ajustes')),
                        DropdownMenuItem(value: 'baja', child: Text('Bajas')),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _filtroTipo = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: _seleccionarFechaInicio,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Fecha inicio',
                                border: OutlineInputBorder(),
                              ),
                              child: Text(
                                _fechaInicio == null 
                                    ? 'Seleccionar' 
                                    : '${_fechaInicio!.day}/${_fechaInicio!.month}/${_fechaInicio!.year}',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: _seleccionarFechaFin,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Fecha fin',
                                border: OutlineInputBorder(),
                              ),
                              child: Text(
                                _fechaFin == null 
                                    ? 'Seleccionar' 
                                    : '${_fechaFin!.day}/${_fechaFin!.month}/${_fechaFin!.year}',
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _limpiarFiltros,
                            child: const Text('Limpiar'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _aplicarFiltros,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Aplicar'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Lista de movimientos
            Expanded(
              child: Consumer<MovimientoProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (provider.error != null) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 48, color: Colors.red),
                          const SizedBox(height: 16),
                          Text('Error: ${provider.error}'),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => provider.cargarMovimientos(),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    );
                  }

                  final movimientos = _filtrarMovimientos(provider.movimientos);
                  
                  if (movimientos.isEmpty) {
                    return const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text(
                            'No hay movimientos',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: movimientos.length,
                    itemBuilder: (context, index) {
                      final mov = movimientos[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: mov.colorTipo.withOpacity(0.1),
                            child: Icon(mov.iconoTipo, color: mov.colorTipo),
                          ),
                          title: Text(mov.productoNombre),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${mov.tipoTexto} · ${mov.cantidad} unidades'),
                              Text(
                                '${mov.fecha.day}/${mov.fecha.month}/${mov.fecha.year} ${mov.fecha.hour}:${mov.fecha.minute}',
                                style: const TextStyle(fontSize: 12),
                              ),
                              if (mov.motivo != null)
                                Text('Motivo: ${mov.motivo}', style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '\$${mov.total.toStringAsFixed(2)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: mov.tipo == 'venta' ? Colors.green : Colors.blue,
                                ),
                              ),
                              Text(
                                '\$${mov.precioUnitario.toStringAsFixed(2)} c/u',
                                style: const TextStyle(fontSize: 10, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Movimiento> _filtrarMovimientos(List<Movimiento> movimientos) {
    return movimientos.where((mov) {
      // Filtro por tipo
      if (_filtroTipo != 'todos' && mov.tipo != _filtroTipo) {
        return false;
      }
      
      // Filtro por fecha inicio
      if (_fechaInicio != null && mov.fecha.isBefore(_fechaInicio!)) {
        return false;
      }
      
      // Filtro por fecha fin
      if (_fechaFin != null && mov.fecha.isAfter(_fechaFin!)) {
        return false;
      }
      
      return true;
    }).toList();
  }

  Future<void> _seleccionarFechaInicio() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaInicio ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha != null) {
      setState(() {
        _fechaInicio = fecha;
      });
    }
  }

  Future<void> _seleccionarFechaFin() async {
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaFin ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (fecha != null) {
      setState(() {
        _fechaFin = fecha;
      });
    }
  }

  void _limpiarFiltros() {
    setState(() {
      _filtroTipo = 'todos';
      _fechaInicio = null;
      _fechaFin = null;
    });
  }

  void _aplicarFiltros() {
    // Solo notificar al provider para que se actualice la lista
    setState(() {});
  }
}