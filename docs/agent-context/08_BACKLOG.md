# Backlog y hoja de ruta

Pendientes técnicos del proyecto. En Todoist solo quedan los hitos generales;
el detalle vive aquí. Marca cada casilla al terminarla y actualiza
`05_CURRENT_STATUS.md` al cerrar una fase.

Última actualización: **18 de diciembre de 2026**.

## Estado de partida

El MVP local está terminado y se generó el APK `dist/SurtiDespensa-MVP-1.0.0.apk`
(17 de diciembre de 2026): recetas, planeador flexible, lista de compras,
recordatorios locales e historial, sobre SQLite y con 33 pruebas.

## Hoja de ruta hacia la versión 1.1 (cuenta y sincronización)

Se trabaja en casa: fines de semana y días libres. Esfuerzo estimado: 7 a 8 días
efectivos. Todo el trabajo de SurtiDespensa se hace en febrero, después del
lanzamiento de Juchari Uandakua (29 de enero de 2027), para no empalmarse.

| Fase | Contenido | Esfuerzo | Fecha propuesta |
|---|---|---|---|
| A | Cierre y validación del MVP 1.0 | 0.5 día | 6 feb 2027 |
| B | Diseño de la sincronización (decisiones antes de código) | 1 día | 7 feb 2027 |
| C | Supabase: esquema, RLS y cuenta | 2 días | 14 feb 2027 (13 y 14 feb) |
| D | Sincronización offline first | 3 a 4 días | 27 feb 2027 (20, 21 y 27 feb) |
| E | Cierre y APK 1.1 | 0.5 a 1 día | 28 feb 2027 |

### Fase A · Cierre y validación del MVP 1.0

- [ ] Segunda ronda de validación manual en Android:
  - [ ] periodo flexible y porciones tomadas de la receta;
  - [ ] edición y borrado;
  - [ ] comidas libres y momentos personalizados;
  - [ ] sustituciones y productos manuales;
  - [ ] tamaños de pantalla distintos.
- [ ] Validar la migración de la base desde una instalación anterior.
- [ ] Validar el permiso de notificaciones (Android 13 o posterior) y que los recordatorios lleguen.
- [ ] Registrar hallazgos y corregir solo los bloqueadores. Las mejoras van a "Ideas".
- [ ] Si hubo correcciones, generar un APK 1.0.x.
- [ ] Actualizar `05_CURRENT_STATUS.md`. La fecha de referencia sigue siendo el 25 de octubre.

### Fase B · Diseño de la sincronización

Ningún código de sincronización hasta cerrar estas decisiones (ver "Decisiones
pendientes" en `07_DECISIONS_AND_GLOSSARY.md`).

- [ ] Política de resolución de conflictos (por ejemplo, el último cambio gana por registro, con `updated_at`) y sus excepciones.
- [ ] Estrategia de las fotografías históricas de recetas y listas.
- [ ] Política de recordatorios cuando un plan se sincroniza entre dispositivos.
- [ ] Esquema de Postgres espejo de SQLite, con `owner_id`, `updated_at` y `deleted_at`.
- [ ] Row Level Security: cada usuario ve y modifica solo lo suyo.
- [ ] Cola local de cambios (`sync_queue`): operación, entidad, id, datos e intentos.
- [ ] `RemoteDataSource` por feature y repositorio sincronizado como decorador del repositorio SQLite. La UI no conoce Supabase.
- [ ] Registrar las decisiones nuevas (D-017 en adelante) en `07_DECISIONS_AND_GLOSSARY.md`.

### Fase C · Supabase, esquema, RLS y cuenta

- [ ] Crear el proyecto de Supabase. Las llaves van por `--dart-define` o un archivo ignorado, nunca en Git.
- [ ] Migraciones SQL del esquema y políticas RLS.
- [ ] Probar RLS con dos usuarios.
- [ ] Agregar `supabase_flutter`, justificando el paquete según `AGENTS.md`.
- [ ] Cuenta opcional: crear cuenta, iniciar sesión, cerrar sesión y recuperar contraseña.
- [ ] Al crear cuenta, vincular los datos locales existentes al usuario.

### Fase D · Sincronización offline first

- [ ] Migración de SQLite: columnas de sincronización (`updated_at`, `deleted_at` y el estado de sync) en las tablas que se sincronizan.
- [ ] Registrar en la cola cada cambio local confirmado.
- [ ] Envío (push) con reintentos y sin bloquear la UI.
- [ ] Descarga (pull) incremental por `updated_at`.
- [ ] Aplicar la política de conflictos, con pruebas.
- [ ] Orden de integración: catálogo de productos → recetas → planes → compras → historial.
- [ ] Preferencias: cualquier red, solo Wi-Fi o manual.
- [ ] Indicador del estado de sincronización en la UI.

### Fase E · Cierre de la versión 1.1

- [ ] Prueba con dos dispositivos (emulador y teléfono):
  - [ ] crear datos sin conexión y sincronizar;
  - [ ] cambiar de dispositivo;
  - [ ] recuperar la cuenta.
- [ ] Correr `dart format`, `flutter analyze` y `flutter test` sin errores.
- [ ] Generar el APK 1.1.0 en `dist/`.
- [ ] Actualizar `05_CURRENT_STATUS.md` y el manual de desarrollo.

## Ideas fuera de la versión 1.1

- Compartir recetas y editarlas en colaboración.
- Recomendaciones basadas en el historial.
- Publicación en Google Play e iOS.
- Detección automática de categorías y conversión de unidades incompatibles.

## Historial: plan original del MVP (septiembre de 2026)

El plan detallado se cargó en Todoist desde `SurtiDespensa_MVP_Todoist.csv` (raíz
del repo). Esas tareas se retiraron de Todoist el 2026-12-18 porque el código
ya las cubre:

| Bloque original | Dónde quedó en el código |
|---|---|
| Semana 1 · Fundamentos y modelos | `features/recipes/models/` (`measurement_unit`, `ingredient`, `quantity`, `recipe_ingredient`, `recipe`, `serving_scale`) |
| Semanas 1 y 2 · SQLite local | `core/database/database_config.dart` y los repositorios `sqlite_*` |
| Semana 2 · Catálogo y formulario | `features/recipes/presentation/` y `app/router/app_router.dart` |
| Semana 3 · Planificador semanal | `features/planner/`, ampliado a periodo flexible de 1 a 14 días |
| Semana 4 · Lista de compras | `features/shopping/` (generador, procedencias, sustituciones) |
| Cierre · Historial y calidad | `features/history/`, 33 pruebas y el APK 1.0.0 |

Ideas anteriores que estaban en otro proyecto de Todoist:

- "Diseño BD", "FrontEnd Inicio", "FrontEnd Nueva receta" y "Lista de ingredientes a surtir": cubiertas por el MVP local.
- "Creación de la base de datos en Supabase" y "Login que registre usuarios en Supabase": pasan a la Fase C.
