// lib/widgets/app_drawer.dart

import 'package:flutter/material.dart';

class AppDrawer extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onItemSelected;

  const AppDrawer({
    super.key,
    required this.selectedIndex,
    required this.onItemSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: Colors.blue.shade50,
        child: Column(
          children: [
            // Header del drawer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.blue,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.inventory_2,
                      size: 50,
                      color: Colors.blue,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Sistema de Inventario',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Versión 2.0',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            
            // Items del menú
            Expanded(
              child: ListView(
                children: [
                  _buildDrawerItem(
                    index: 0,
                    icon: Icons.dashboard,
                    title: 'Dashboard',
                    isSelected: selectedIndex == 0,
                  ),
                  _buildDrawerItem(
                    index: 1,
                    icon: Icons.inventory,
                    title: 'Productos',
                    isSelected: selectedIndex == 1,
                  ),
                  _buildDrawerItem(
                    index: 2,
                    icon: Icons.shopping_cart,
                    title: 'Registrar Venta',
                    isSelected: selectedIndex == 2,
                  ),
                  _buildDrawerItem(
                    index: 3,
                    icon: Icons.remove_shopping_cart,
                    title: 'Dar de Baja',
                    isSelected: selectedIndex == 3,
                  ),
                  _buildDrawerItem(
                    index: 4,
                    icon: Icons.people, // ← Cambiar a Icons.people para Usuarios
                    title: 'Usuarios',   // ← Cambiar título a Usuarios
                    isSelected: selectedIndex == 4,
                  ),
                  _buildDrawerItem(
                    index: 5,
                    icon: Icons.assessment, // ← Mover Assessment a Reportes
                    title: 'Reportes',       // ← Mover Reportes aquí
                    isSelected: selectedIndex == 5,
                  ),
                  const Divider(height: 32, thickness: 1),
                  _buildDrawerItem(
                    index: 6,
                    icon: Icons.settings,
                    title: 'Configuración',
                    isSelected: selectedIndex == 6,
                  ),
                  _buildDrawerItem(
                    index: 7,
                    icon: Icons.help,
                    title: 'Ayuda',
                    isSelected: selectedIndex == 7,
                  ),
                ],
              ),
            ),
            
            // Footer
            Container(
              padding: const EdgeInsets.all(16),
              child: const Text(
                '© 2024 - Tu Empresa',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerItem({
    required int index,
    required IconData icon,
    required String title,
    required bool isSelected,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: isSelected ? Colors.blue : Colors.transparent,
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: isSelected ? Colors.white : Colors.blue.shade700,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.blue.shade900,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () => onItemSelected(index),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}