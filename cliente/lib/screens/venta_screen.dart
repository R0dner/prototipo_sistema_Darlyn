// lib/screens/venta_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/producto_provider.dart';
import '../models/producto.dart';
import '../services/api_service.dart';
import '../providers/auth_provider.dart';

class VentaScreen extends StatefulWidget {
  const VentaScreen({super.key});

  @override
  State<VentaScreen> createState() => _VentaScreenState();
}

class _VentaScreenState extends State<VentaScreen> {
  final List<Map<String, dynamic>> _carrito = [];
  Producto? _productoSeleccionado;
  final _cantidadController = TextEditingController();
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
              'Registrar Venta',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Selecciona productos y cantidades para registrar una venta',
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
                      'Agregar Producto al Carrito',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Producto>(
                      value: _productoSeleccionado,
                      hint: const Text('Seleccionar producto...'),
                      isExpanded: true,
                      items: productoProvider.productos
                          .where((p) => p.stock > 0)
                          .map((producto) {
                        return DropdownMenuItem<Producto>(
                          value: producto,
                          child: Text(
                            '${producto.nombre} - Stock: ${producto.stock} - \$${producto.precio.toStringAsFixed(2)}',
                          ),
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
                    if (_productoSeleccionado != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _cantidadController,
                              decoration: const InputDecoration(
                                labelText: 'Cantidad',
                                border: OutlineInputBorder(),
                                prefixIcon: Icon(Icons.numbers),
                              ),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _agregarAlCarrito,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: const Text('AGREGAR'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Carrito de ventas
            Expanded(
              child: Card(
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Carrito de Ventas',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_carrito.isEmpty)
                        const Expanded(
                          child: Center(
                            child: Text('No hay productos en el carrito'),
                          ),
                        )
                      else
                        Expanded(
                          child: ListView.builder(
                            itemCount: _carrito.length,
                            itemBuilder: (context, index) {
                              final item = _carrito[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  title: Text(item['nombre']),
                                  subtitle: Text(
                                      'Cantidad: ${item['cantidad']} x \$${item['precio'].toStringAsFixed(2)}'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '\$${(item['cantidad'] * item['precio']).toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _eliminarDelCarrito(index),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      if (_carrito.isNotEmpty) ...[
                        const Divider(),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total:',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '\$${_calcularTotal().toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.green,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _isLoading ? null : _procesarVenta,
                            icon: const Icon(Icons.shopping_cart_checkout),
                            label: _isLoading
                                ? const CircularProgressIndicator(color: Colors.white)
                                : const Text(
                                    'PROCESAR VENTA',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _agregarAlCarrito() {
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
      _mostrarError('Stock insuficiente. Disponible: ${_productoSeleccionado!.stock}');
      return;
    }

    setState(() {
      _carrito.add({
        'id': _productoSeleccionado!.id,
        'nombre': _productoSeleccionado!.nombre,
        'precio': _productoSeleccionado!.precio,
        'cantidad': cantidad,
      });
      _productoSeleccionado = null;
      _cantidadController.clear();
    });
  }

  void _eliminarDelCarrito(int index) {
    setState(() {
      _carrito.removeAt(index);
    });
  }

  double _calcularTotal() {
    double total = 0;
    for (var item in _carrito) {
      total += item['cantidad'] * item['precio'];
    }
    return total;
  }

  Future<void> _procesarVenta() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      if (authProvider.token == null) {
        throw Exception('No hay sesión activa');
      }

      final productosVendidos = _carrito.map((item) {
        return {
          'id': item['id'],
          'cantidad': item['cantidad'],
        };
      }).toList();

      // Pasar el token al método
      final resultado = await _apiService.registrarVenta(
        productosVendidos, 
        authProvider.token!,
      );

      if (context.mounted) {
        await Provider.of<ProductoProvider>(context, listen: false)
            .cargarProductos();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${resultado['message']}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        setState(() {
          _carrito.clear();
        });
      }
    } catch (e) {
      if (context.mounted) {
        _mostrarError(e.toString().replaceAll('Exception: ', ''));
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
    super.dispose();
  }
}