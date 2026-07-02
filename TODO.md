# TODO — myoning

Pendientes vivos del proyecto, en orden de impacto. Lo HECHO vive en
`STATE.md`; aquí solo lo que falta. Actualizado: 2026-06-10.

## 🔑 Acciones tuyas (Samuel) — cortas y desbloquean cosas

- [ ] **Crear el template de notificación en Meta** (~10 min, despierta la
  notificación de pedidos al dueño — el código ya está listo y dormido):
  1. Meta Business Manager → WhatsApp → Templates → crear tipo **UTILITY**.
  2. Cuerpo sugerido: `Nuevo pedido en {{1}}: {{2}} por {{3}}. Revísalo en
     myoning.com/admin` (3 variables: tienda · "3 ítems" · "$12.500").
  3. Aprobado el template: agregar `WHATSAPP_ORDER_TEMPLATE=<nombre>` a
     `.env.prod` (y `.env.staging` para probarla — ahí llega a tu teléfono
     por el override) + `systemctl restart` de los services. Sin deploy.
- [ ] **Probar como humano el flujo completo** — decisión de Samuel
  (2026-07-02): las pruebas serán DIRECTO EN PROD con el flujo 100 % real
  (OTP de verdad a su teléfono, su tienda, pedidos que llegan a su WhatsApp),
  porque aún no hay lanzamiento público. Staging queda como demo/laboratorio.
  Nota: en prod no hay upgrade gratis ni dev-login (correcto) — si quiere
  probar Gold/Diamond ahí, Claude le sube el tier por consola a pedido.
- [ ] **Cierre de la ventana de rollback Flutter** — EN PAUSA por decisión de
  Samuel (2026-07-02): "aún no borres nada". No borrar árbol Flutter,
  `bin/legacy/`, backups del apex ni nada, hasta orden explícita.
- [ ] (Opcional) Revisar en Cloudflare el **robots.txt gestionado** que
  bloquea bots de IA — decisión de negocio si quieres que ChatGPT/Perplexity
  puedan citar tiendas.
- [ ] (Cuando onboardee el primer dueño real) **endurecer el workflow**:
  deploys a prod con aprobación previa (nota en CLAUDE.md).

## 🛠 Producto — siguiente tanda (por prioridad)

- [ ] **Pago real de upgrade** (MercadoPago o Stripe) — hoy el CTA de prod es
  contacto por WhatsApp; el revenue depende de esto.
- [ ] **Vista detalle de pedido + paginación en Pedidos** — la lista plana
  con chips no escala pasado el centenar de pedidos.
- [ ] **Stock con señal** — hoy es manual y decorativo: decrementar al pedir
  o auto-marcar agotado al llegar a 0.
- [ ] **UX menores anotadas por la certificación QA**:
  - [ ] "+ Nuevo" deshabilitado al tope del plan (hoy avisa después de
    llenar el formulario) + link directo a Métricas en el flash.
  - [ ] Acción primaria "siguiente paso" por pedido (6 botones de estado es
    denso en móvil).
  - [ ] Debounce del "Disponible ✓" en onboarding (hoy aparece muy temprano).
  - [ ] Split valor/etiqueta de los días de atención (los valores quedan en
    español también para usuarios EN).

## 🌅 Horizonte (B5 — sin apuro)

- [ ] Cerrar tienda definitivamente / eliminar cuenta.
- [ ] UI de "cerrar sesión en todos lados" (el backend ya existe:
  `Auth.rotate_session_token/1`).
- [ ] Mapa de tiendas (requiere lat/lng en el schema primero).
- [ ] Multi-categoría por tienda + admin de categoría (tu brainstorm del
  edificio/comuna/categoría).
- [ ] Charts e historial en Métricas (hoy: números del momento).
- [ ] PWA (manifest + instalable) y, después, apps móviles.
- [ ] Emails transaccionales (hoy: cero email, todo WhatsApp).
- [ ] Accesibilidad: aria-live en flashes, skip-nav.

## ⚙️ Ops pendientes

- [ ] **Backup OFFSITE**: el pg_backup diario quedó reparado el 2026-07-02
  (llevaba meses fallando con nombres de DB de la era pre-pivot), pero los
  dumps viven en el MISMO disco del VPS — si el disco muere, mueren con él.
  Falta copiar a otro lado (Hetzner Storage Box / S3 / rclone a Drive).
- [ ] Sentry (u otro) para que los errores de prod avisen solos — requiere
  crear cuenta y DSN.
- [ ] Restringir nginx a los rangos de IP de Cloudflare (hoy el origen
  escucha público; el rate limit ya no es spoofeable, pero defensa extra).
- [ ] Podar el JSON API legacy del Flutter retirado (después de cerrar la
  ventana de rollback).
- [ ] Algún día: subir el VPS a OTP 26+ y re-pin de `compose.yaml` (y de
  paso retirar el JWT hecho a mano por Joken).
