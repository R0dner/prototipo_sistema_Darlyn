// server.js - Sistema de Inventario Completo

const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const mysql = require('mysql2');
const { body, validationResult } = require('express-validator');

const app = express();
const port = 3000;

// Middlewares
app.use(cors());
app.use(bodyParser.json());

// --- CONEXIÓN A MYSQL ---
const connection = mysql.createConnection({
    host: 'localhost',
    user: 'root',
    password: '69827095Roni.', // ← CAMBIA ESTO por tu contraseña real
    database: 'inventario_db'
});

connection.connect((err) => {
    if (err) {
        console.error('Error conectando a MySQL:', err);
        return;
    }
    console.log('✅ Conectado a MySQL');
});

// ============================================
// ENDPOINTS DE PRODUCTOS (CRUD)
// ============================================

// 1. OBTENER TODOS LOS PRODUCTOS (GET)
app.get('/api/productos', (req, res) => {
    connection.query('SELECT * FROM productos ORDER BY id DESC', (err, results) => {
        if (err) {
            console.error('Error:', err);
            return res.status(500).json({ error: 'Error del servidor' });
        }
        // Convertir precios a número
        const productos = results.map(p => ({
            ...p,
            precio: parseFloat(p.precio)
        }));
        res.json(productos);
    });
});

// 2. OBTENER UN PRODUCTO POR ID (GET)
app.get('/api/productos/:id', (req, res) => {
    const id = req.params.id;
    connection.query('SELECT * FROM productos WHERE id = ?', [id], (err, results) => {
        if (err) {
            return res.status(500).json({ error: 'Error del servidor' });
        }
        if (results.length === 0) {
            return res.status(404).json({ error: 'Producto no encontrado' });
        }
        const producto = {
            ...results[0],
            precio: parseFloat(results[0].precio)
        };
        res.json(producto);
    });
});

// 3. CREAR UN NUEVO PRODUCTO (POST)
app.post('/api/productos', [
    body('nombre').notEmpty().withMessage('El nombre es obligatorio').isLength({ min: 3 }),
    body('precio').isNumeric().withMessage('El precio debe ser un número').custom(value => value > 0),
    body('stock').isInt({ min: 0 }).withMessage('El stock debe ser un número positivo')
], (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    const { nombre, precio, stock } = req.body;
    
    connection.query(
        'INSERT INTO productos (nombre, precio, stock) VALUES (?, ?, ?)',
        [nombre, precio, stock],
        (err, result) => {
            if (err) {
                console.error('Error al insertar:', err);
                return res.status(500).json({ error: 'Error del servidor' });
            }
            
            res.status(201).json({
                id: result.insertId,
                nombre: nombre,
                precio: parseFloat(precio),
                stock: stock
            });
        }
    );
});

// 4. ACTUALIZAR UN PRODUCTO (PUT)
app.put('/api/productos/:id', [
    body('nombre').optional().isLength({ min: 3 }),
    body('precio').optional().isNumeric(),
    body('stock').optional().isInt({ min: 0 })
], (req, res) => {
    const id = req.params.id;
    const { nombre, precio, stock } = req.body;
    
    let updates = [];
    let values = [];
    
    if (nombre) {
        updates.push('nombre = ?');
        values.push(nombre);
    }
    if (precio) {
        updates.push('precio = ?');
        values.push(precio);
    }
    if (stock !== undefined) {
        updates.push('stock = ?');
        values.push(stock);
    }
    
    if (updates.length === 0) {
        return res.status(400).json({ error: 'No hay campos para actualizar' });
    }
    
    values.push(id);
    
    connection.query(
        `UPDATE productos SET ${updates.join(', ')} WHERE id = ?`,
        values,
        (err, result) => {
            if (err) {
                console.error('Error al actualizar:', err);
                return res.status(500).json({ error: 'Error del servidor' });
            }
            
            if (result.affectedRows === 0) {
                return res.status(404).json({ error: 'Producto no encontrado' });
            }
            
            connection.query('SELECT * FROM productos WHERE id = ?', [id], (err, updated) => {
                if (err) {
                    return res.json({ message: 'Producto actualizado' });
                }
                const producto = {
                    ...updated[0],
                    precio: parseFloat(updated[0].precio)
                };
                res.json(producto);
            });
        }
    );
});

// 5. ELIMINAR UN PRODUCTO (DELETE)
app.delete('/api/productos/:id', (req, res) => {
    const id = req.params.id;
    
    connection.query('DELETE FROM productos WHERE id = ?', [id], (err, result) => {
        if (err) {
            console.error('Error al eliminar:', err);
            return res.status(500).json({ error: 'Error del servidor' });
        }
        
        if (result.affectedRows === 0) {
            return res.status(404).json({ error: 'Producto no encontrado' });
        }
        
        res.json({ message: 'Producto eliminado correctamente' });
    });
});

// ============================================
// ENDPOINTS PARA VENTAS
// ============================================

// 6. REGISTRAR UNA VENTA (POST)
app.post('/api/ventas', (req, res) => {
    const { productosVendidos } = req.body;
    
    if (!productosVendidos || !Array.isArray(productosVendidos) || productosVendidos.length === 0) {
        return res.status(400).json({ error: 'Se requiere un array de productos' });
    }
    
    connection.beginTransaction(err => {
        if (err) {
            return res.status(500).json({ error: 'Error en transacción' });
        }
        
        let totalVenta = 0;
        let productosActualizados = 0;
        let errorEncontrado = false;
        
        productosVendidos.forEach((item, index) => {
            if (errorEncontrado) return;
            
            connection.query(
                'SELECT stock, precio FROM productos WHERE id = ?',
                [item.id],
                (err, results) => {
                    if (err || errorEncontrado) {
                        errorEncontrado = true;
                        return connection.rollback(() => {
                            res.status(500).json({ error: 'Error verificando stock' });
                        });
                    }
                    
                    if (results.length === 0) {
                        errorEncontrado = true;
                        return connection.rollback(() => {
                            res.status(404).json({ error: `Producto ${item.id} no encontrado` });
                        });
                    }
                    
                    const producto = results[0];
                    if (producto.stock < item.cantidad) {
                        errorEncontrado = true;
                        return connection.rollback(() => {
                            res.status(400).json({ 
                                error: `Stock insuficiente para producto ${item.id}. Disponible: ${producto.stock}`
                            });
                        });
                    }
                    
                    connection.query(
                        'UPDATE productos SET stock = stock - ? WHERE id = ?',
                        [item.cantidad, item.id],
                        (err) => {
                            if (err || errorEncontrado) {
                                errorEncontrado = true;
                                return connection.rollback(() => {
                                    res.status(500).json({ error: 'Error actualizando stock' });
                                });
                            }
                            
                            totalVenta += producto.precio * item.cantidad;
                            productosActualizados++;
                            
                            if (productosActualizados === productosVendidos.length && !errorEncontrado) {
                                connection.commit(err => {
                                    if (err) {
                                        return connection.rollback(() => {
                                            res.status(500).json({ error: 'Error haciendo commit' });
                                        });
                                    }
                                    res.json({ 
                                        message: 'Venta registrada exitosamente',
                                        total: totalVenta,
                                        productos: productosVendidos
                                    });
                                });
                            }
                        }
                    );
                }
            );
        });
    });
});

// ============================================
// NUEVOS ENDPOINTS PARA DASHBOARD
// ============================================

// 7. OBTENER ESTADÍSTICAS DEL INVENTARIO (NUEVO)
app.get('/api/dashboard/stats', (req, res) => {
    const queries = {
        totalProductos: 'SELECT COUNT(*) as total FROM productos',
        totalStock: 'SELECT SUM(stock) as total FROM productos',
        valorTotal: 'SELECT SUM(precio * stock) as valor FROM productos',
        bajoStock: 'SELECT COUNT(*) as total FROM productos WHERE stock < 10',
        sinStock: 'SELECT COUNT(*) as total FROM productos WHERE stock = 0'
    };

    connection.query(queries.totalProductos, (err, totalProd) => {
        if (err) return res.status(500).json({ error: err.message });
        
        connection.query(queries.totalStock, (err, totalStock) => {
            if (err) return res.status(500).json({ error: err.message });
            
            connection.query(queries.valorTotal, (err, valorTotal) => {
                if (err) return res.status(500).json({ error: err.message });
                
                connection.query(queries.bajoStock, (err, bajoStock) => {
                    if (err) return res.status(500).json({ error: err.message });
                    
                    connection.query(queries.sinStock, (err, sinStock) => {
                        if (err) return res.status(500).json({ error: err.message });
                        
                        res.json({
                            totalProductos: totalProd[0].total,
                            totalUnidades: totalStock[0].total || 0,
                            valorTotal: parseFloat(valorTotal[0].valor || 0),
                            productosBajoStock: bajoStock[0].total,
                            productosSinStock: sinStock[0].total
                        });
                    });
                });
            });
        });
    });
});

// 8. OBTENER PRODUCTOS CON BAJO STOCK (NUEVO)
app.get('/api/productos/bajo-stock/:limite', (req, res) => {
    // Si no viene límite o no es número, usar 10 como valor por defecto
    const limite = parseInt(req.params.limite) || 10;
    
    connection.query(
        'SELECT * FROM productos WHERE stock < ? ORDER BY stock ASC',
        [limite],
        (err, results) => {
            if (err) return res.status(500).json({ error: err.message });
            
            const productos = results.map(p => ({
                ...p,
                precio: parseFloat(p.precio)
            }));
            res.json(productos);
        }
    );
});

// 9. REGISTRAR BAJA DE PRODUCTO (NUEVO)
app.post('/api/productos/baja', [
    body('id').isInt(),
    body('cantidad').isInt({ min: 1 }),
    body('motivo').optional().isString()
], (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    const { id, cantidad, motivo } = req.body;

    connection.beginTransaction(err => {
        if (err) return res.status(500).json({ error: 'Error en transacción' });

        connection.query(
            'SELECT stock FROM productos WHERE id = ?',
            [id],
            (err, results) => {
                if (err) {
                    return connection.rollback(() => {
                        res.status(500).json({ error: err.message });
                    });
                }

                if (results.length === 0) {
                    return connection.rollback(() => {
                        res.status(404).json({ error: 'Producto no encontrado' });
                    });
                }

                const stockActual = results[0].stock;
                if (stockActual < cantidad) {
                    return connection.rollback(() => {
                        res.status(400).json({ 
                            error: `Stock insuficiente. Disponible: ${stockActual}` 
                        });
                    });
                }

                connection.query(
                    'UPDATE productos SET stock = stock - ? WHERE id = ?',
                    [cantidad, id],
                    (err) => {
                        if (err) {
                            return connection.rollback(() => {
                                res.status(500).json({ error: err.message });
                            });
                        }

                        connection.commit(err => {
                            if (err) {
                                return connection.rollback(() => {
                                    res.status(500).json({ error: err.message });
                                });
                            }

                            res.json({ 
                                message: 'Baja registrada exitosamente',
                                productoId: id,
                                cantidad: cantidad,
                                nuevoStock: stockActual - cantidad,
                                motivo: motivo || 'No especificado'
                            });
                        });
                    }
                );
            }
        );
    });
});

// Iniciar servidor
app.listen(port, () => {
    console.log(`🚀 Servidor backend en http://localhost:${port}`);
    console.log(`📦 Endpoints disponibles:`);
    console.log(`   ✅ GET    /api/productos`);
    console.log(`   ✅ GET    /api/productos/:id`);
    console.log(`   ✅ POST   /api/productos`);
    console.log(`   ✅ PUT    /api/productos/:id`);
    console.log(`   ✅ DELETE /api/productos/:id`);
    console.log(`   ✅ POST   /api/ventas`);
    console.log(`   ✅ GET    /api/dashboard/stats (NUEVO)`);
    console.log(`   ✅ GET    /api/productos/bajo-stock/:limite (NUEVO)`);
    console.log(`   ✅ POST   /api/productos/baja (NUEVO)`);
});