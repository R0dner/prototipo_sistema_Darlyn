// lib/screens/ajustar_stock_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/producto_provider.dart';
import '../providers/auth_provider.dart';
import '../services/api_service.dart';
import '../models/producto.dart';

class AjustarStockScreen extends StatefulWidget {
  final Producto producto;

  const AjustarStockScreen({super.key, required this.producto});

  @override
  State<AjustarStockScreen> createState() => _AjustarStockScreenState();
}

class _AjustarStockScreenState extends State<AjustarStockScreen> {
  final _cantidadController = TextEditingController();
  final _motivoController = TextEditingController();
  bool _isAumento = true;
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ajustar Stock: ${widget.producto.nombre}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Stock Actual:',
                          style: TextStyle(fontSize: 16),
                        ),
                        Text(
                          '${widget.producto.stock} unidades',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Precio:',
                          style: TextStyle(fontSize: 16),
                        ),
                        Text(
                          '\$${widget.producto.precio.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tipo de Ajuste',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTipoButton(
                            'Aumentar',
                            Icons.add_circle,
                            Colors.green,
                            true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTipoButton(
                            'Disminuir',
                            Icons.remove_circle,
                            Colors.orange,
                            false,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextFormField(
                      controller: _cantidadController,
                      decoration: InputDecoration(
                        labelText: _isAumento ? 'Cantidad a aumentar' : 'Cantidad a disminuir',
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.numbers),
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _motivoController,
                      decoration: const InputDecoration(
                        labelText: 'Motivo del ajuste',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                        hintText: 'Ej: Compra a proveedor, ajuste de inventario, etc.',
                      ),
                      maxLines: 2,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _realizarAjuste,
                icon: const Icon(Icons.save),
                label: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        _isAumento ? 'AUMENTAR STOCK' : 'DISMINUIR STOCK',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isAumento ? Colors.green : Colors.orange,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTipoButton(String label, IconData icon, Color color, bool esAumento) {
    final isSelected = _isAumento == esAumento;
    
    return InkWell(
      onTap: () {
        setState(() {
          _isAumento = esAumento;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? color.withOpacity(0.1) : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _realizarAjuste() async {
    final cantidadText = _cantidadController.text;
    if (cantidadText.isEmpty) {
      _mostrarError('Ingresa una cantidad');
      return;
    }

    final cantidad = int.tryParse(cantidadText);
    if (cantidad == null || cantidad <= 0) {
      _mostrarError('Ingresa una cantidad válida');
      return;
    }

    final motivo = _motivoController.text.trim();
    if (motivo.isEmpty) {
      _mostrarError('Ingresa un motivo para el ajuste');
      return;
    }

    final cantidadFinal = _isAumento ? cantidad : -cantidad;

    if (!_isAumento && widget.producto.stock < cantidad) {
      _mostrarError('Stock insuficiente. Disponible: ${widget.producto.stock}');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final apiService = ApiService();
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      
      if (authProvider.token == null) {
        throw Exception('No hay sesión activa');
      }

      final resultado = await apiService.ajustarStock(
        widget.producto.id,
        cantidadFinal,
        motivo,
        authProvider.token!,
      );

      if (context.mounted) {
        await Provider.of<ProductoProvider>(context, listen: false)
            .cargarProductos();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ ${resultado['message']}'),
            backgroundColor: Colors.green,
          ),
        );

        Navigator.pop(context);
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