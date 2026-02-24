// server.js - Sistema de Inventario Completo con Autenticación

const express = require('express');
const cors = require('cors');
const bodyParser = require('body-parser');
const mysql = require('mysql2');
const { body, validationResult } = require('express-validator');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');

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
    
    // Crear tabla de usuarios si no existe
    crearTablaUsuarios();
});

// Función para crear la tabla de usuarios
function crearTablaUsuarios() {
    const sql = `
        CREATE TABLE IF NOT EXISTS usuarios (
            id INT AUTO_INCREMENT PRIMARY KEY,
            nombre VARCHAR(100) NOT NULL,
            email VARCHAR(100) UNIQUE NOT NULL,
            password VARCHAR(255) NOT NULL,
            rol ENUM('admin', 'vendedor', 'invitado') DEFAULT 'vendedor',
            activo BOOLEAN DEFAULT true,
            fecha_creacion TIMESTAMP DEFAULT CURRENT_TIMESTAMP
        )
    `;
    
    connection.query(sql, (err) => {
        if (err) {
            console.error('Error creando tabla usuarios:', err);
        } else {
            console.log('✅ Tabla usuarios verificada/creada');
            crearUsuarioAdminPorDefecto();
        }
    });
}

// Función para crear usuario admin por defecto
async function crearUsuarioAdminPorDefecto() {
    const email = 'admin@ejemplo.com';
    const password = 'admin123';
    
    // Verificar si ya existe
    connection.query('SELECT * FROM usuarios WHERE email = ?', [email], async (err, results) => {
        if (err) {
            console.error('Error verificando admin:', err);
            return;
        }
        
        if (results.length === 0) {
            // Crear usuario admin
            const salt = await bcrypt.genSalt(10);
            const hashedPassword = await bcrypt.hash(password, salt);
            
            connection.query(
                'INSERT INTO usuarios (nombre, email, password, rol) VALUES (?, ?, ?, ?)',
                ['Administrador', email, hashedPassword, 'admin'],
                (err) => {
                    if (err) {
                        console.error('Error creando admin:', err);
                    } else {
                        console.log('✅ Usuario admin creado: admin@ejemplo.com / admin123');
                    }
                }
            );
        } else {
            console.log('✅ Usuario admin ya existe');
        }
    });
}

// ============================================
// MIDDLEWARE DE AUTENTICACIÓN
// ============================================

// Verificar token JWT
function verificarToken(req, res, next) {
    const authHeader = req.headers['authorization'];
    const token = authHeader && authHeader.split(' ')[1]; // Bearer TOKEN
    
    if (!token) {
        return res.status(401).json({ error: 'Token no proporcionado' });
    }
    
    jwt.verify(token, 'secreto_super_seguro_cambiame', (err, decoded) => {
        if (err) {
            return res.status(403).json({ error: 'Token inválido' });
        }
        req.usuarioId = decoded.id;
        req.usuarioNombre = decoded.nombre; // ← AGREGAR ESTA LÍNEA
        req.usuarioRol = decoded.rol;
        next();
    });
}

// Verificar si es admin
function esAdmin(req, res, next) {
    if (req.usuarioRol !== 'admin') {
        return res.status(403).json({ error: 'Acceso denegado. Se requiere rol admin' });
    }
    next();
}

// ============================================
// ENDPOINTS DE AUTENTICACIÓN
// ============================================

// REGISTRO (solo para desarrollo, en producción solo admin puede crear usuarios)
app.post('/api/auth/register', [
    body('nombre').notEmpty().withMessage('El nombre es obligatorio'),
    body('email').isEmail().withMessage('Email inválido'),
    body('password').isLength({ min: 6 }).withMessage('La contraseña debe tener al menos 6 caracteres'),
    body('rol').optional().isIn(['admin', 'vendedor', 'invitado'])
], async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    const { nombre, email, password, rol = 'vendedor' } = req.body;

    try {
        // Verificar si el email ya existe
        connection.query('SELECT * FROM usuarios WHERE email = ?', [email], async (err, results) => {
            if (err) {
                return res.status(500).json({ error: 'Error del servidor' });
            }
            
            if (results.length > 0) {
                return res.status(400).json({ error: 'El email ya está registrado' });
            }
            
            // Encriptar contraseña
            const salt = await bcrypt.genSalt(10);
            const hashedPassword = await bcrypt.hash(password, salt);
            
            // Insertar usuario
            connection.query(
                'INSERT INTO usuarios (nombre, email, password, rol) VALUES (?, ?, ?, ?)',
                [nombre, email, hashedPassword, rol],
                (err, result) => {
                    if (err) {
                        return res.status(500).json({ error: 'Error creando usuario' });
                    }
                    
                    res.status(201).json({
                        message: 'Usuario creado exitosamente',
                        usuario: {
                            id: result.insertId,
                            nombre,
                            email,
                            rol
                        }
                    });
                }
            );
        });
    } catch (error) {
        res.status(500).json({ error: 'Error del servidor' });
    }
});

// LOGIN
app.post('/api/auth/login', [
    body('email').isEmail().withMessage('Email inválido'),
    body('password').notEmpty().withMessage('La contraseña es obligatoria')
], async (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    const { email, password } = req.body;

    try {
        connection.query('SELECT * FROM usuarios WHERE email = ?', [email], async (err, results) => {
            if (err) {
                return res.status(500).json({ error: 'Error del servidor' });
            }
            
            if (results.length === 0) {
                return res.status(401).json({ error: 'Credenciales incorrectas' });
            }
            
            const usuario = results[0];
            
            // Verificar contraseña
            const passwordValida = await bcrypt.compare(password, usuario.password);
            
            if (!passwordValida) {
                return res.status(401).json({ error: 'Credenciales incorrectas' });
            }
            
            // Verificar si está activo
            if (!usuario.activo) {
                return res.status(401).json({ error: 'Usuario inactivo' });
            }
            
            // Generar token JWT
            const token = jwt.sign(
                { 
                    id: usuario.id, 
                    email: usuario.email,
                    rol: usuario.rol,
                    nombre: usuario.nombre
                },
                'secreto_super_seguro_cambiame',
                { expiresIn: '24h' }
            );
            
            res.json({
                token,
                usuario: {
                    id: usuario.id,
                    nombre: usuario.nombre,
                    email: usuario.email,
                    rol: usuario.rol
                }
            });
        });
    } catch (error) {
        res.status(500).json({ error: 'Error del servidor' });
    }
});

// OBTENER TODOS LOS USUARIOS (solo admin)
app.get('/api/auth/usuarios', verificarToken, esAdmin, (req, res) => {
    connection.query(
        'SELECT id, nombre, email, rol, activo, fecha_creacion FROM usuarios ORDER BY id DESC',
        (err, results) => {
            if (err) {
                return res.status(500).json({ error: 'Error del servidor' });
            }
            res.json(results);
        }
    );
});

// ACTUALIZAR USUARIO (solo admin)
app.put('/api/auth/usuarios/:id', verificarToken, esAdmin, [
    body('nombre').optional(),
    body('email').optional().isEmail(),
    body('rol').optional().isIn(['admin', 'vendedor', 'invitado']),
    body('activo').optional().isBoolean()
], (req, res) => {
    const id = req.params.id;
    const { nombre, email, rol, activo } = req.body;
    
    let updates = [];
    let values = [];
    
    if (nombre) {
        updates.push('nombre = ?');
        values.push(nombre);
    }
    if (email) {
        updates.push('email = ?');
        values.push(email);
    }
    if (rol) {
        updates.push('rol = ?');
        values.push(rol);
    }
    if (activo !== undefined) {
        updates.push('activo = ?');
        values.push(activo);
    }
    
    if (updates.length === 0) {
        return res.status(400).json({ error: 'No hay campos para actualizar' });
    }
    
    values.push(id);
    
    connection.query(
        `UPDATE usuarios SET ${updates.join(', ')} WHERE id = ?`,
        values,
        (err, result) => {
            if (err) {
                return res.status(500).json({ error: 'Error actualizando usuario' });
            }
            
            if (result.affectedRows === 0) {
                return res.status(404).json({ error: 'Usuario no encontrado' });
            }
            
            res.json({ message: 'Usuario actualizado correctamente' });
        }
    );
});

// ELIMINAR USUARIO (solo admin)
app.delete('/api/auth/usuarios/:id', verificarToken, esAdmin, (req, res) => {
    const id = req.params.id;
    
    // Evitar que se elimine a sí mismo
    if (id == req.usuarioId) {
        return res.status(400).json({ error: 'No puedes eliminarte a ti mismo' });
    }
    
    connection.query('DELETE FROM usuarios WHERE id = ?', [id], (err, result) => {
        if (err) {
            return res.status(500).json({ error: 'Error eliminando usuario' });
        }
        
        if (result.affectedRows === 0) {
            return res.status(404).json({ error: 'Usuario no encontrado' });
        }
        
        res.json({ message: 'Usuario eliminado correctamente' });
    });
});

// ============================================
// TUS ENDPOINTS EXISTENTES (PRODUCTOS, VENTAS, DASHBOARD)
// ============================================

// ... (aquí van todos tus endpoints anteriores de productos, ventas, dashboard, etc.)

// IMPORTANTE: Mantén todos tus endpoints anteriores aquí
// Por ejemplo:
app.get('/api/productos', (req, res) => {
    connection.query('SELECT * FROM productos ORDER BY id DESC', (err, results) => {
        if (err) {
            console.error('Error:', err);
            return res.status(500).json({ error: 'Error del servidor' });
        }
        const productos = results.map(p => ({
            ...p,
            precio: parseFloat(p.precio)
        }));
        res.json(productos);
    });
});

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

app.get('/api/productos/bajo-stock/:limite', (req, res) => {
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

app.post('/api/productos/baja', (req, res) => {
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

// ============================================
// NUEVOS ENDPOINTS PARA MOVIMIENTOS/HISTORIAL
// ============================================

// Crear tabla de movimientos si no existe
function crearTablaMovimientos() {
    const sql = `
        CREATE TABLE IF NOT EXISTS movimientos (
            id INT AUTO_INCREMENT PRIMARY KEY,
            producto_id INT NOT NULL,
            producto_nombre VARCHAR(255) NOT NULL,
            tipo ENUM('venta', 'ajuste', 'baja') NOT NULL,
            cantidad INT NOT NULL,
            precio_unitario DECIMAL(10,2) NOT NULL,
            total DECIMAL(10,2) NOT NULL,
            motivo TEXT,
            usuario_id INT,
            usuario_nombre VARCHAR(100),
            fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
            FOREIGN KEY (producto_id) REFERENCES productos(id) ON DELETE CASCADE
        )
    `;
    
    connection.query(sql, (err) => {
        if (err) {
            console.error('Error creando tabla movimientos:', err);
        } else {
            console.log('✅ Tabla movimientos verificada/creada');
        }
    });
}

// Llamar a esta función después de conectar a MySQL
// Agrega esta línea después de connection.connect()
crearTablaMovimientos();

// Obtener historial de movimientos
app.get('/api/movimientos', (req, res) => {
    const limite = req.query.limite || 50;
    connection.query(
        `SELECT m.*, p.nombre as producto_nombre 
         FROM movimientos m
         JOIN productos p ON m.producto_id = p.id
         ORDER BY m.fecha DESC 
         LIMIT ?`,
        [parseInt(limite)],
        (err, results) => {
            if (err) {
                console.error('Error obteniendo movimientos:', err);
                return res.status(500).json({ error: 'Error del servidor' });
            }
            res.json(results);
        }
    );
});

// Obtener movimientos por producto
app.get('/api/movimientos/producto/:productoId', (req, res) => {
    const productoId = req.params.productoId;
    connection.query(
        'SELECT * FROM movimientos WHERE producto_id = ? ORDER BY fecha DESC LIMIT 20',
        [productoId],
        (err, results) => {
            if (err) {
                return res.status(500).json({ error: 'Error del servidor' });
            }
            res.json(results);
        }
    );
});


// ============================================
// ENDPOINT PARA REGISTRAR VENTAS (CON MOVIMIENTOS)
// ============================================

app.post('/api/ventas', verificarToken, (req, res) => {
    const { productosVendidos } = req.body;
    const usuario = req.usuarioNombre || 'Sistema';
    const usuarioId = req.usuarioId || null;
    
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
        let itemsProcesados = [];
        
        productosVendidos.forEach((item, index) => {
            if (errorEncontrado) return;
            
            connection.query(
                'SELECT * FROM productos WHERE id = ?',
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
                                error: `Stock insuficiente para ${producto.nombre}. Disponible: ${producto.stock}`
                            });
                        });
                    }
                    
                    // Guardar datos del producto antes de actualizar
                    itemsProcesados.push({
                        id: producto.id,
                        nombre: producto.nombre,
                        precio: producto.precio,
                        cantidad: item.cantidad,
                        stockAnterior: producto.stock
                    });
                    
                    // Actualizar stock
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
                            
                            const totalProducto = producto.precio * item.cantidad;
                            totalVenta += totalProducto;
                            
                            // Registrar movimiento en el historial
                            connection.query(
                                `INSERT INTO movimientos 
                                (producto_id, producto_nombre, tipo, cantidad, precio_unitario, total, usuario_id, usuario_nombre) 
                                VALUES (?, ?, 'venta', ?, ?, ?, ?, ?)`,
                                [
                                    item.id, 
                                    producto.nombre, 
                                    -item.cantidad, // Cantidad negativa para ventas
                                    producto.precio, 
                                    totalProducto,
                                    usuarioId,
                                    usuario
                                ],
                                (err) => {
                                    if (err || errorEncontrado) {
                                        console.error('Error registrando movimiento:', err);
                                        // No hacemos rollback solo por el movimiento, continuamos
                                    }
                                    
                                    productosActualizados++;
                                    
                                    if (productosActualizados === productosVendidos.length && !errorEncontrado) {
                                        connection.commit(err => {
                                            if (err) {
                                                return connection.rollback(() => {
                                                    res.status(500).json({ error: 'Error haciendo commit' });
                                                });
                                            }
                                            
                                            // Obtener productos actualizados para devolver
                                            connection.query(
                                                'SELECT * FROM productos WHERE id IN (?)',
                                                [itemsProcesados.map(p => p.id)],
                                                (err, productosActualizadosInfo) => {
                                                    res.json({ 
                                                        message: 'Venta registrada exitosamente',
                                                        total: totalVenta,
                                                        productos: productosVendidos,
                                                        productosActualizados: productosActualizadosInfo
                                                    });
                                                }
                                            );
                                        });
                                    }
                                }
                            );
                        }
                    );
                }
            );
        });
    });
});

// ============================================
// NUEVO ENDPOINT PARA AJUSTAR STOCK (aumentar/disminuir manualmente)
// ============================================

app.post('/api/productos/ajustar-stock', verificarToken, [
    body('id').isInt(),
    body('cantidad').isInt(),
    body('motivo').optional().isString()
], (req, res) => {
    const errors = validationResult(req);
    if (!errors.isEmpty()) {
        return res.status(400).json({ errors: errors.array() });
    }

    const { id, cantidad, motivo } = req.body;
    const usuario = req.usuarioNombre || 'Sistema';
    const usuarioId = req.usuarioId || null;

    connection.beginTransaction(err => {
        if (err) return res.status(500).json({ error: 'Error en transacción' });

        connection.query(
            'SELECT * FROM productos WHERE id = ?',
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

                const producto = results[0];
                const nuevoStock = producto.stock + cantidad;
                
                if (nuevoStock < 0) {
                    return connection.rollback(() => {
                        res.status(400).json({ 
                            error: `Stock no puede ser negativo. Actual: ${producto.stock}`
                        });
                    });
                }

                // Actualizar stock
                connection.query(
                    'UPDATE productos SET stock = ? WHERE id = ?',
                    [nuevoStock, id],
                    (err) => {
                        if (err) {
                            return connection.rollback(() => {
                                res.status(500).json({ error: err.message });
                            });
                        }

                        // Registrar movimiento como 'ajuste'
                        const tipo = cantidad > 0 ? 'ajuste' : 'baja';
                        const total = producto.precio * Math.abs(cantidad);
                        
                        connection.query(
                            `INSERT INTO movimientos 
                            (producto_id, producto_nombre, tipo, cantidad, precio_unitario, total, motivo, usuario_id, usuario_nombre) 
                            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
                            [
                                id, 
                                producto.nombre, 
                                tipo, 
                                cantidad, 
                                producto.precio, 
                                total,
                                motivo || (cantidad > 0 ? 'Ajuste manual' : 'Baja manual'),
                                usuarioId,
                                usuario
                            ],
                            (err) => {
                                if (err) {
                                    return connection.rollback(() => {
                                        res.status(500).json({ error: 'Error registrando movimiento' });
                                    });
                                }

                                connection.commit(err => {
                                    if (err) {
                                        return connection.rollback(() => {
                                            res.status(500).json({ error: err.message });
                                        });
                                    }

                                    res.json({ 
                                        message: cantidad > 0 ? 'Stock aumentado' : 'Stock disminuido',
                                        productoId: id,
                                        cantidadAnterior: producto.stock,
                                        cantidadNueva: nuevoStock,
                                        diferencia: cantidad
                                    });
                                });
                            }
                        );
                    }
                );
            }
        );
    });
});
// Agrega aquí TODOS tus otros endpoints (ventas, etc.)

// ============================================
// INICIAR SERVIDOR
// ============================================
app.listen(port, () => {
    console.log(`🚀 Servidor backend en http://localhost:${port}`);
    console.log(`📦 Endpoints disponibles:`);
    console.log(`   🔐 POST   /api/auth/login`);
    console.log(`   🔐 POST   /api/auth/register`);
    console.log(`   🔐 GET    /api/auth/usuarios`);
    console.log(`   🔐 PUT    /api/auth/usuarios/:id`);
    console.log(`   🔐 DELETE /api/auth/usuarios/:id`);
    console.log(`   📦 GET    /api/productos`);
    console.log(`   📦 GET    /api/dashboard/stats`);
    console.log(`   📦 GET    /api/productos/bajo-stock/:limite`);
    console.log(`   📦 POST   /api/productos/baja`);
    console.log(`   📦 POST   /api/ventas`); // ← AGREGAR ESTA LÍNEA
    console.log(`   📦 GET    /api/movimientos`); // ← AGREGAR ESTA LÍNEA
    console.log(`   📦 POST   /api/productos/ajustar-stock`); // ← AGREGAR ESTA LÍNEA
});
    // Agrega aquí todos tus otros endpoints
