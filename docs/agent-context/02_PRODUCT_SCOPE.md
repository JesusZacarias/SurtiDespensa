# Alcance del producto

## Recorrido principal del MVP

```text
Crear recetas y reutilizar productos del catálogo
    → Elegir un periodo de 1 a 14 días
    → Planear comidas usando las porciones base
    → Finalizar plan y generar lista consolidada
    → Revisar existencias, ajustar comidas y comprar
    → Resolver pendientes y concluir el plan
    → Confirmar comidas preparadas
    → Conservar historial
```

## Funciones incluidas

### Recetas

- Catálogo personal.
- Crear, consultar, editar y eliminar recetas.
- Ingredientes, cantidades, unidades y porciones base.
- Categorías definidas inicialmente de manera manual.
- Una receta no puede repetir el mismo ingrediente dentro de sí misma.
- El ingrediente se sugiere desde un catálogo local y el usuario puede crear uno.
- La misma receta puede planearse varias veces durante un periodo.

### Planeación por periodo

- Varias comidas por día.
- Momentos: desayuno, comida, cena, colación y personalizados.
- Las cantidades usan las porciones definidas en la receta. El ajuste por
  aparición queda oculto y reservado como función avanzada futura.
- Comidas libres: comer fuera, pedir comida o preparar sobras.
- Mover comidas entre días. El drag and drop es deseable, pero debe existir una
  alternativa accesible como “Mover a…”.
- Consultar en un modal los ingredientes escalados de cada comida planeada.
- Finalizar el plan para entregar sus ingredientes a Compras.
- Permitir cambios mientras la compra permanezca activa.
- Bloquear agregar, mover o eliminar comidas cuando la compra se complete.
- El usuario elige fecha inicial y final (máximo 14 días).
- Solo puede existir un plan abierto; el siguiente comienza al concluirlo.

### Lista de compras

- Generación desde el plan activo.
- Escalado de ingredientes según las personas.
- Consolidación únicamente entre cantidades y unidades compatibles.
- Detalle de procedencia de cada cantidad.
- Artículos añadidos manualmente.
- Secciones Alimentos, Hogar, Cuidado personal y Otros.
- Catálogo general precargado y productos personalizados reutilizables.
- Fecha visible en que se necesita cada alimento.
- Revisión de productos disponibles en casa.
- Estados de compra y sustituciones.
- Una sustitución se aplica solo a esa lista; no modifica la receta de origen.
- Retirar una comida durante la compra y recalcular solo sus aportaciones.
- Marcar un producto como no encontrado sin cerrar el plan.
- Si quedan pendientes al concluir, elegir entre mantener abierto, marcar que
  ya no se necesitan o pasarlos al siguiente plan.
- Ocultar la lista activa al concluir; el detalle permanece en Historial.
- Recordatorios locales para alimentos en su fecha de necesidad y recordatorios
  diarios de hogar/cuidado personal hasta finalizar el periodo.

### Historial

- Finalización de listas.
- Confirmación de las comidas realmente preparadas.
- La receta y la lista histórica conservan una fotografía lógica de los datos
  utilizados; editar una receta no debe reescribir el pasado.

### Cuenta y sincronización

- La cuenta no es obligatoria para comenzar.
- Se requiere para respaldo, recuperación y cambio de dispositivo.
- SQLite conserva la fuente local de trabajo.
- Supabase permite autenticación y sincronización individual.
- Preferencias: cualquier red, solo Wi-Fi o sincronización manual.

## Fuera del MVP inicial

- Recomendaciones automáticas basadas en historial.
- Compartición y edición colaborativa de recetas.
- Detección automática avanzada de categorías.
- Integraciones con supermercados, inventarios o precios.
- Conversión inteligente de unidades incompatibles.
- Publicación para iOS.

## Reglas de negocio esenciales

- Una receta contiene uno o más ingredientes.
- Un ingrediente puede pertenecer a muchas recetas.
- Un plan puede incluir muchas recetas y una receta puede aparecer en
  muchas listas o días.
- Las cantidades deben ser finitas y mayores que cero.
- Las porciones base deben ser enteras y mayores que cero.
- Cambiar una receta no debe modificar listas históricas finalizadas.
- Cambiar o eliminar una sustitución no debe reescribir otras semanas.
- `MealPlan` transita `planning → shopping → completed`.
- No puede crearse otro plan mientras exista uno en `planning` o `shopping`.
- Un plan solo se completa con todos los artículos resueltos o después de que
  el usuario decida explícitamente qué hacer con los pendientes.
- Retirar una comida desde Compras también la retira del plan activo.
- Los borrados que deban sincronizarse requerirán borrado lógico.

