import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/producto_provider.dart';
import '../services/api_service.dart';  // ← Este es el que faltaba
import '../models/producto.dart';

class BajaScreen extends StatefulWidget {
  const BajaScreen({super.key});

  @override
  State<BajaScreen> createState() => _BajaScreenState();
}

class _BajaScreenState extends State<BajaScreen> {
  Producto? _productoSeleccionado;
  final _cantidadController = TextEditingController();
  final _motivoController = TextEditingController();
  bool _isLoading = false;
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    final productoProvider = Provider.of<ProductoProvider>(context);

    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Dar de Baja Productos',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Registra salidas de inventario por daño, pérdida o ajuste',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),

            // Selector de producto
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Seleccionar Producto',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Producto>(
                      value: _productoSeleccionado,
                      hint: const Text('Buscar producto...'),
                      isExpanded: true,
                      items: productoProvider.productos.map((producto) {
                        return DropdownMenuItem<Producto>(
                          value: producto,
                          child: Text('${producto.nombre} (Stock: ${producto.stock})'),
                        );
                      }).toList(),
                      onChanged: (producto) {
                        setState(() {
                          _productoSeleccionado = producto;
                        });
                      },
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            if (_productoSeleccionado != null) ...[
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Detalles de la Baja',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Stock disponible
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.inventory, color: Colors.blue),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Stock disponible: ${_productoSeleccionado!.stock} unidades',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Cantidad a dar de baja
                      TextFormField(
                        controller: _cantidadController,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad a dar de baja',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.numbers),
                        ),
                        keyboardType: TextInputType.number,
                      ),
                      
                      const SizedBox(height: 16),
                      
                      // Motivo
                      TextFormField(
                        controller: _motivoController,
                        decoration: const InputDecoration(
                          labelText: 'Motivo de la baja',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                          hintText: 'Ej: Producto dañado, vencido, pérdida, etc.',
                        ),
                        maxLines: 3,
                      ),
                      
                      const SizedBox(height: 24),
                      
                      // Botón de registrar
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: _isLoading ? null : _registrarBaja,
                          icon: const Icon(Icons.check_circle),
                          label: _isLoading
                              ? const CircularProgressIndicator(color: Colors.white)
                              : const Text(
                                  'REGISTRAR BAJA',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _registrarBaja() async {
    if (_productoSeleccionado == null) {
      _mostrarError('Selecciona un producto');
      return;
    }

    final cantidad = int.tryParse(_cantidadController.text);
    if (cantidad == null || cantidad <= 0) {
      _mostrarError('Ingresa una cantidad válida');
      return;
    }

    if (cantidad > _productoSeleccionado!.stock) {
      _mostrarError('La cantidad no puede ser mayor al stock disponible');
      return;
    }

    final motivo = _motivoController.text.trim();
    if (motivo.isEmpty) {
      _mostrarError('Ingresa un motivo para la baja');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final resultado = await _apiService.registrarBaja(
        _productoSeleccionado!.id,
        cantidad,
        motivo,
      );

      if (context.mounted) {
        // Recargar productos
        await Provider.of<ProductoProvider>(context, listen: false)
            .cargarProductos();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Baja registrada: ${resultado['message']}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Limpiar formulario
        setState(() {
          _productoSeleccionado = null;
          _cantidadController.clear();
          _motivoController.clear();
        });
      }
    } catch (e) {
      if (context.mounted) {
        _mostrarError(e.toString());
      }
    } finally {
      if (context.mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('❌ $mensaje'),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    _motivoController.dispose();
    super.dispose();
  }
}