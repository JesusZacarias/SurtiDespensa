# Decisiones y glosario

## Registro de decisiones

### D-001 · Flutter como cliente móvil

**Estado:** aceptada.
**Motivo:** experiencia previa del desarrollador, una base para Android e iOS y
ecosistema apropiado para interfaces móviles.

### D-002 · SQLite como fuente local

**Estado:** aceptada.
**Motivo:** la aplicación debe funcionar offline y el desarrollador ya conoce
SQLite. `sqflite` será el adaptador inicial.

### D-003 · Supabase como backend

**Estado:** aceptada para fase de sincronización.
**Motivo:** autenticación, Postgres, políticas RLS y menor carga operativa.

### D-004 · Cuenta opcional

**Estado:** aceptada.
**Motivo:** el usuario puede comenzar sin fricción; la cuenta se solicita para
respaldo, cambio de dispositivo y futuras funciones compartidas.

### D-005 · Arquitectura pragmática por features

**Estado:** aceptada.
**Motivo:** conserva separación y capacidad de prueba sin la complejidad de una
Clean Architecture estricta. Usa modelos, presentation y data por feature.

### D-006 · Provider y GoRouter

**Estado:** aceptada.
**Motivo:** herramientas conocidas, suficientes para el MVP y compatibles con
el enfoque de ViewModels y navegación declarativa.

### D-007 · IDs UUID locales

**Estado:** aceptada.
**Motivo:** permiten crear datos sin conexión y reducen conflictos al sincronizar.

### D-008 · MVP local antes de Supabase

**Estado:** aceptada.
**Motivo:** completar y validar el recorrido de negocio sin introducir todavía
autenticación, red ni resolución de conflictos.

### D-009 · Drag and drop con alternativa accesible

**Estado:** aceptada.
**Motivo:** enseñar e incorporar la interacción solicitada sin convertirla en
la única forma de mover una comida; “Mover a…” cubre accesibilidad y precisión.

### D-010 · La compra completada cierra la semana

**Estado:** aceptada.
**Motivo:** finalizar el plan crea una lista todavía ajustable. Solo finalizar
la compra bloquea agregar, mover o eliminar comidas, limpia la vista activa y
conserva el snapshot en Historial. Retirar una comida durante la compra también
la retira del plan y recalcula las cantidades compartidas.

### D-011 · Sustitución limitada a una compra

**Estado:** aceptada.
**Motivo:** sustituir responde normalmente a disponibilidad o preferencia de esa
semana. La lista conserva el ingrediente original y la nota de reemplazo; no
edita la receta ni modifica listas completadas.

### D-012 · Separar planeación futura de ejecución semanal

**Estado:** reemplazada por D-013.

### D-013 · Periodo flexible y un solo plan abierto

**Estado:** aceptada.
**Motivo:** las compras no siempre se realizan el mismo día. El usuario elige
entre 1 y 14 días y debe resolver o transferir pendientes antes del siguiente.

### D-014 · Porciones definidas por la receta

**Estado:** aceptada.
**Motivo:** se oculta el ajuste redundante al planear. El dato interno permanece
para una función avanzada futura sin forzar una migración destructiva.

### D-015 · Catálogo común de productos

**Estado:** aceptada.
**Motivo:** reduce duplicados, alimenta autocompletado y reúne alimentos, hogar
y cuidado personal sin convertir la app en una lista genérica desconectada.

### D-016 · Recordatorios locales

**Estado:** aceptada para Android.
**Motivo:** aportan valor offline. `ReminderService` evita acoplar ViewModels al
plugin y permitirá cambiar la implementación al agregar sincronización.

## Decisiones pendientes

- Política de resolución de conflictos de sincronización.
- Estrategia exacta para fotografías históricas de recetas/listas.
- Política de recordatorios cuando un plan se sincronice entre dispositivos.

## Glosario

- **Recipe:** definición reutilizable de una comida con porciones base.
- **Ingredient:** producto normalizado que puede aparecer en varias recetas.
- **RecipeIngredient:** relación que añade cantidad y unidad a un ingrediente.
- **Base servings:** personas para las que fueron capturadas las cantidades.
- **Meal plan:** periodo flexible de 1 a 14 días; solo uno permanece abierto.
- **Planned meal:** aparición de una receta en un día y momento concretos.
- **Free meal:** evento que no requiere una receta, como comer fuera o sobras.
- **Shopping list:** resultado consolidado de un plan abierto.
- **Source breakdown / procedencia:** detalle de qué recetas aportan cada cantidad.
- **Snapshot histórico:** copia lógica inmutable de la información usada cuando
  se finalizó una lista.
- **Offline first:** el dispositivo local es capaz de completar las operaciones
  esenciales y sincroniza después.
- **Repository:** puerta de acceso a datos que evita que la UI dependa de SQLite
  o Supabase.
- **ViewModel:** estado y acciones que conectan una pantalla con el repositorio.
- **JWT:** token firmado que representa la sesión autenticada; se estudiará al
  integrar Supabase Auth.

