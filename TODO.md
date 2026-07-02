# TODO — myoning

Pendientes vivos del proyecto, en orden de impacto. Lo HECHO vive en
`STATE.md`; aquí solo lo que falta. Actualizado: 2026-06-10.

## 🔑 Acciones tuyas (Samuel) — cortas y desbloquean cosas

- [ ] **Crear el mensaje de "pedido nuevo" en el panel de WhatsApp** (~10 min).
  ¿Para qué? Para que cuando un cliente haga un pedido, al dueño de la tienda
  le llegue un WhatsApp avisándole. El código ya está listo; solo falta que
  WhatsApp apruebe el texto del mensaje (ellos exigen aprobar cualquier
  mensaje que una empresa manda "en frío").

  **TU PARTE (en el navegador, sin nada técnico):**
  1. Entra a **https://business.facebook.com** con tu Facebook (es el panel
     de empresas de Meta — el mismo sitio donde en mayo verificamos MYONING
     SPA y creamos el mensaje del código de login).
  2. Busca en el menú **WhatsApp Manager** (a veces aparece como
     "Administrador de WhatsApp") y elige la cuenta **MyOning**.
  3. Entra a **Plantillas de mensajes** ("Message templates") → botón
     **Crear plantilla**.
  4. Te pedirá 3 cosas:
     - **Categoría**: elige **Utilidad** (Utility) — NO Marketing.
     - **Nombre**: escribe `pedido_nuevo` (minúsculas, sin espacios).
     - **Idioma**: Español.
  5. En el **cuerpo del mensaje** escribe esto (las llaves dobles se agregan
     con el botón "Agregar variable", no las tipees a mano):
     `Nuevo pedido en {{1}}: {{2}} por {{3}}. Revísalo en myoning.com/admin`
  6. Meta te pedirá **ejemplos** de las variables; pon: `Las tortas de Vero`,
     `3 ítems`, `$12.500`.
  7. **Enviar para revisión**. La aprobación suele tardar de minutos a horas.
  8. Cuando diga "Aprobada" → **avísame y listo, el resto es mío**.

  **MI PARTE (Claude, cuando avises):** configurar el servidor para usar la
  plantilla y hacer una prueba contigo (te haces un pedido y te llega el
  WhatsApp). Sin deploy, 5 minutos.

  **Plan B si el panel de Meta te marea**: lo hacemos juntos en una sesión —
  me vas contando qué ves en pantalla y te guío clic por clic (o conectas la
  extensión de Chrome y navego yo contigo mirando).
- [ ] **Probar como humano el flujo completo** — decisión de Samuel
  (2026-07-02): las pruebas serán DIRECTO EN PROD con el flujo 100 % real
  (OTP de verdad a su teléfono, su tienda, pedidos que llegan a su WhatsApp),
  porque aún no hay lanzamiento público. Staging queda como demo/laboratorio.
  Nota: en prod no hay upgrade gratis ni dev-login (correcto) — si quiere
  probar Gold/Diamond ahí, Claude le sube el tier por consola a pedido.
- [ ] **Cierre de la ventana de rollback Flutter** — EN PAUSA por decisión de
  Samuel (2026-07-02): "aún no borres nada". No borrar árbol Flutter,
  `bin/legacy/`, backups del apex ni nada, hasta orden explícita.
- [ ] (Opcional, decisión de negocio) **¿Quieres que las IAs (ChatGPT,
  Perplexity) puedan encontrar y citar las tiendas de myoning?** Hoy están
  bloqueadas por una opción de Cloudflare (el servicio que protege el sitio).
  Si tu respuesta es "sí, que nos encuentren", solo dímelo — lo cambiamos
  juntos, no hay que tocar nada solo.
- [ ] (Automático — lo aplica Claude cuando llegue el primer dueño real
  ajeno) Endurecer el flujo: desde ese día ningún cambio entra a producción
  sin tu visto bueno explícito.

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
