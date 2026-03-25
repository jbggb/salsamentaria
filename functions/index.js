const { onDocumentCreated, onDocumentUpdated } = require("firebase-functions/v2/firestore");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

// ══════════════════════════════════════════════════════════════
// HELPER: Enviar notificación a un usuario por su UID
// Lee SOLO el campo 'fcmToken' — campo único y consistente
// ══════════════════════════════════════════════════════════════
async function enviarNotificacion(uid, titulo, cuerpo, datos = {}) {
  try {
    const userDoc = await db.collection("usuarios").doc(uid).get();
    if (!userDoc.exists) {
      console.log(`⚠️ Usuario ${uid} no existe`);
      return;
    }

    const token = userDoc.data().fcmToken;
    if (!token) {
      console.log(`⚠️ Usuario ${uid} sin fcmToken`);
      return;
    }

    await admin.messaging().send({
      token,
      notification: { title: titulo, body: cuerpo },
      data: datos,
      android: {
        priority: "high",
        notification: {
          channelId: "el_gran_molino_channel",
          sound: "default",
        },
      },
      apns: {
        payload: { aps: { sound: "default", badge: 1 } },
      },
    });

    console.log(`✅ Notif enviada a ${uid}: ${titulo}`);
  } catch (e) {
    // Token inválido — limpiarlo de Firestore
    if (
      e.code === "messaging/invalid-registration-token" ||
      e.code === "messaging/registration-token-not-registered"
    ) {
      await db.collection("usuarios").doc(uid).update({
        fcmToken: admin.firestore.FieldValue.delete(),
      });
      console.log(`🗑️ Token inválido eliminado para ${uid}`);
    } else {
      console.error(`❌ Error notif a ${uid}:`, e);
    }
  }
}

// HELPER: Obtener todos los clientes con token válido
// No filtra por rol para no excluir usuarios sin ese campo
async function obtenerClientesConToken() {
  const snap = await db.collection("usuarios").get();
  return snap.docs.filter(
    (doc) =>
      doc.data().fcmToken &&
      // Incluir si no tiene rol (usuario normal) o si su rol es "cliente"
      (doc.data().rol === "cliente" || !doc.data().rol)
  );
}

// ══════════════════════════════════════════════════════════════
// 1. PEDIDOS
// ══════════════════════════════════════════════════════════════

// ── 1.1 NUEVO PEDIDO → admins ────────────────────────────────
exports.onNuevoPedido = onDocumentCreated("pedido/{pedidoId}", async (event) => {
  const pedido = event.data.data();
  const nombre = pedido.nombreCliente || "Un cliente";
  const total = (pedido.total || 0).toFixed(0);
  const numero = pedido.numeroPedido || event.params.pedidoId;

  const adminsSnap = await db
    .collection("administradores")
    .where("activo", "==", true)
    .get();

  await Promise.all(
    adminsSnap.docs.map((doc) =>
      enviarNotificacion(
        doc.id,
        "🛒 Nuevo pedido",
        `${nombre} pidió $${total} (${numero})`,
        { tipo: "nuevo_pedido", idPedido: event.params.pedidoId }
      )
    )
  );
});

// ── 1.2 CAMBIO DE ESTADO → cliente ───────────────────────────
exports.onEstadoPedidoCambiado = onDocumentUpdated("pedido/{pedidoId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  // Solo actuar si el estado realmente cambió
  if (antes.estado === despues.estado) return;

  const uid = despues.idCliente;
  if (!uid) return;

  const numero = despues.numeroPedido || "Tu pedido";

  const mensajes = {
    confirmado: {
      titulo: "✅ Pedido confirmado",
      cuerpo: `${numero} fue confirmado. ¡Lo estamos preparando!`,
    },
    preparando: {
      titulo: "👨‍🍳 Preparando tu pedido",
      cuerpo: `${numero} está siendo preparado.`,
    },
    enviado: {
      titulo: "🚚 ¡En camino!",
      cuerpo: `${numero} fue despachado. ¡Pronto llega!`,
    },
    entregado: {
      titulo: "🎉 Pedido entregado",
      cuerpo: `${numero} fue entregado. ¡Gracias por tu compra!`,
    },
    cancelado: {
      titulo: "❌ Pedido cancelado",
      cuerpo: `${numero} fue cancelado. Contáctanos si tienes dudas.`,
    },
  };

  const info = mensajes[despues.estado];
  if (!info) return;

  await enviarNotificacion(uid, info.titulo, info.cuerpo, {
    tipo: "estado_pedido",
    estado: despues.estado,
    idPedido: event.params.pedidoId,
  });
});

// ══════════════════════════════════════════════════════════════
// 2. PRODUCTOS
// ══════════════════════════════════════════════════════════════

// ── 2.1 NUEVO PRODUCTO → todos los clientes ──────────────────
exports.onNuevoProducto = onDocumentCreated("productos/{productoId}", async (event) => {
  const producto = event.data.data();

  // Solo notificar si el producto está activo
  if (producto.activo === false) return;

  const nombre = producto.nombre || "Nuevo producto";
  const precio = (producto.precio || 0).toFixed(0);
  const categoria = producto.categoria || "";

  const clientes = await obtenerClientesConToken();
  if (clientes.length === 0) return;

  await Promise.all(
    clientes.map((doc) =>
      enviarNotificacion(
        doc.id,
        "🆕 Nuevo producto disponible",
        `${nombre} - $${precio}${categoria ? " en " + categoria : ""}`,
        {
          tipo: "nuevo_producto",
          idProducto: event.params.productoId,
        }
      )
    )
  );

  console.log(`✅ Notificado a ${clientes.length} clientes`);
});

// ── 2.2 CAMBIO DE PRECIO → clientes ──────────────────────────
exports.onProductoActualizado = onDocumentUpdated("productos/{productoId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  // Ignorar productos inactivos
  if (!despues.activo) return;

  let titulo = "";
  let cuerpo = "";

  if (antes.precio !== despues.precio) {
    const diferencia = despues.precio - antes.precio;
    titulo = diferencia < 0 ? "📉 Bajó de precio" : "📈 Precio actualizado";
    cuerpo = `${despues.nombre}: $${antes.precio} → $${despues.precio}`;
  } else if (antes.activo === false && despues.activo === true) {
    titulo = "✅ Producto disponible nuevamente";
    cuerpo = `${despues.nombre} ya está disponible`;
  } else {
    return; // Sin cambio relevante
  }

  const clientes = await obtenerClientesConToken();
  if (clientes.length === 0) return;

  await Promise.all(
    clientes.map((doc) =>
      enviarNotificacion(doc.id, titulo, cuerpo, {
        tipo: "producto_actualizado",
        idProducto: event.params.productoId,
      })
    )
  );
});

// ── 2.3 STOCK AGOTADO → admins ───────────────────────────────
exports.onStockAgotado = onDocumentUpdated("productos/{productoId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  if (!(antes.stock > 0 && despues.stock === 0)) return;

  const nombre = despues.nombre || "Un producto";
  const adminsSnap = await db
    .collection("administradores")
    .where("activo", "==", true)
    .get();

  await Promise.all(
    adminsSnap.docs.map((doc) =>
      enviarNotificacion(
        doc.id,
        "⚠️ Stock agotado",
        `"${nombre}" se agotó completamente.`,
        { tipo: "stock_agotado", idProducto: event.params.productoId }
      )
    )
  );
});

// ── 2.4 STOCK BAJO (≤5) → admins ─────────────────────────────
exports.onStockBajo = onDocumentUpdated("productos/{productoId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  if (!(antes.stock > 5 && despues.stock <= 5 && despues.stock > 0)) return;

  const nombre = despues.nombre || "Un producto";
  const adminsSnap = await db
    .collection("administradores")
    .where("activo", "==", true)
    .get();

  await Promise.all(
    adminsSnap.docs.map((doc) =>
      enviarNotificacion(
        doc.id,
        "📦 Stock bajo",
        `"${nombre}" tiene solo ${despues.stock} unidades.`,
        { tipo: "stock_bajo", idProducto: event.params.productoId }
      )
    )
  );
});

// ── 2.5 STOCK REPUESTO → admins ──────────────────────────────
exports.onStockRepuesto = onDocumentUpdated("productos/{productoId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  if (!(antes.stock === 0 && despues.stock > 0)) return;

  const nombre = despues.nombre || "Un producto";
  const adminsSnap = await db
    .collection("administradores")
    .where("activo", "==", true)
    .get();

  await Promise.all(
    adminsSnap.docs.map((doc) =>
      enviarNotificacion(
        doc.id,
        "📦 Stock repuesto",
        `"${nombre}" ahora tiene ${despues.stock} unidades.`,
        { tipo: "stock_repuesto", idProducto: event.params.productoId }
      )
    )
  );
});

// ══════════════════════════════════════════════════════════════
// 3. USUARIOS
// ══════════════════════════════════════════════════════════════

// ── 3.1 BIENVENIDA → nuevo usuario ───────────────────────────
// FIX: No usa setTimeout — espera directamente con un delay corto
exports.onNuevoUsuario = onDocumentCreated("usuarios/{userId}", async (event) => {
  const usuario = event.data.data();
  const nombre = usuario.nombre || "Cliente";

  // Esperar 5 segundos para que el token FCM se guarde desde la app
  await new Promise((r) => setTimeout(r, 5000));

  // Releer el documento para obtener el token actualizado
  const userDoc = await db.collection("usuarios").doc(event.params.userId).get();
  const token = userDoc.data()?.fcmToken;

  if (!token) {
    console.log(`⚠️ Sin token para nuevo usuario ${event.params.userId}`);
    return;
  }

  await enviarNotificacion(
    event.params.userId,
    "👋 ¡Bienvenido a El Gran Molino!",
    `Hola ${nombre}, explora el catálogo y haz tu primer pedido.`,
    { tipo: "bienvenida" }
  );
});

// ── 3.2 RECORDATORIO PRIMER PEDIDO → función programada ──────
// FIX: setTimeout de 24h no funciona en Cloud Functions.
// Se reemplaza con una función programada que corre cada día a las 10am.
exports.recordatorioPrimerPedido = onSchedule("every day 10:00", async () => {
  const hace24h = new Date();
  hace24h.setHours(hace24h.getHours() - 24);

  // Usuarios creados hace entre 24h y 48h sin ningún pedido
  const usuariosSnap = await db
    .collection("usuarios")
    .where("creadoEn", ">=", admin.firestore.Timestamp.fromDate(
      new Date(hace24h.getTime() - 24 * 60 * 60 * 1000)
    ))
    .where("creadoEn", "<=", admin.firestore.Timestamp.fromDate(hace24h))
    .get();

  for (const doc of usuariosSnap.docs) {
    const userId = doc.id;

    const pedidosSnap = await db
      .collection("pedido")
      .where("idCliente", "==", userId)
      .limit(1)
      .get();

    if (pedidosSnap.empty) {
      await enviarNotificacion(
        userId,
        "🛒 ¿Ya viste nuestro catálogo?",
        "Tenemos productos frescos esperándote. ¡Haz tu primer pedido!",
        { tipo: "recordatorio_primer_pedido" }
      );
    }
  }
});

// ── 3.3 CUENTA REACTIVADA → usuario ──────────────────────────
exports.onCuentaReactivada = onDocumentUpdated("usuarios/{userId}", async (event) => {
  const antes = event.data.before.data();
  const despues = event.data.after.data();

  if (!(antes.activo === false && despues.activo === true)) return;

  const nombre = despues.nombre || "Cliente";
  await enviarNotificacion(
    event.params.userId,
    "✅ Cuenta reactivada",
    `¡Bienvenido de nuevo, ${nombre}! Tu cuenta fue reactivada.`,
    { tipo: "cuenta_reactivada" }
  );
});

// ══════════════════════════════════════════════════════════════
// 4. CATEGORÍAS → admins
// ══════════════════════════════════════════════════════════════
exports.onNuevaCategoria = onDocumentCreated("tipo_producto/{categoriaId}", async (event) => {
  const categoria = event.data.data();
  const nombre = categoria.nombre || "Nueva categoría";

  const adminsSnap = await db
    .collection("administradores")
    .where("activo", "==", true)
    .get();

  await Promise.all(
    adminsSnap.docs.map((doc) =>
      enviarNotificacion(
        doc.id,
        "🏷️ Nueva categoría creada",
        `Se creó la categoría: ${nombre}`,
        { tipo: "nueva_categoria", categoriaId: event.params.categoriaId }
      )
    )
  );
});