# Estado actual

Fecha de referencia: **25 de octubre de 2026**.

## MVP local implementado

- Navegación principal con cuatro áreas: Recetas, Plan, Compra e Historial.
- CRUD de recetas con categorías, porciones e ingredientes.
- SQLite como fuente persistente de producción.
- Repositorios en memoria para pruebas rápidas y deterministas.
- Borrado lógico de recetas y comidas planeadas, preparado para sync futuro.
- Planeador por periodo flexible (1 a 14 días) con:
  - varias comidas por día;
  - recetas repetidas;
  - porciones base de la receta, sin un segundo selector redundante;
  - desayuno, comida, cena, colación y momento personalizado;
  - comidas libres;
  - drag and drop entre días;
  - alternativa accesible “Mover a…”;
  - modal de ingredientes ajustados a las porciones planeadas;
  - botón para finalizar el plan y enviarlo a Compras;
  - actualización automática de una compra todavía activa;
  - un único plan abierto hasta concluir todos sus pendientes;
  - confirmación de comidas preparadas.
- Lista de compras con:
  - escalado por porciones;
  - consolidación por ingrediente y unidad compatibles;
  - desglose de procedencia;
  - productos manuales;
  - secciones de alimentos, hogar, cuidado personal y otros;
  - fecha de necesidad para cada alimento;
  - estado “no encontrado” y resolución explícita al cerrar;
  - traspaso de pendientes al siguiente plan;
  - existencias en casa;
  - productos comprados;
  - sustituciones;
  - ajuste de comidas desde la compra con recálculo de aportaciones;
  - finalización.
- Catálogo local precargado con alimentos y artículos generales; permite crear
  nombres personalizados y sugerirlos después.
- Recordatorios locales: alimentos el día necesario y artículos del hogar
  diariamente mientras estén pendientes.
- La compra completada deja de mostrar productos activos y ofrece acceso al
  historial; los datos no se eliminan de SQLite.
- Historial de listas finalizadas y comidas confirmadas.
- Estados de carga, vacío, error y operación completada en los flujos centrales.

## Verificación automatizada

- `flutter analyze`: sin problemas.
- `flutter test`: 33 pruebas aprobadas.
- `flutter build apk --debug`: APK recompilado correctamente el 25/10/2026.
- APK: `build/app/outputs/flutter-apk/app-debug.apk`.

## Validación manual realizada en Android

El 17 de octubre de 2026 se comprobó en el emulador Pixel 6:

1. Creación de una receta y persistencia después de cerrar y reabrir la app.
2. Planeación semanal original; debe repetirse la validación con el nuevo
   periodo flexible y porciones definidas en receta.
3. Drag and drop de una comida de lunes a martes.
4. Generación de la lista con escalado de 3 a 2 porciones.
5. Procedencia visible: Jitomate, 2 piezas, aportadas por Mole.
6. Persistencia de la lista después de reiniciar.
7. Marcado de producto comprado, finalización e historial.
8. Confirmación de comida preparada e historial actualizado a 1/1.
9. Bloqueo visible de una semana cuya compra ya fue completada.
10. Modal de una comida con cantidades escaladas.
11. Compras sin productos visibles después de finalizar.

Queda recomendada una segunda ronda exploratoria con más datos: edición y
borrado, comidas libres, momentos personalizados, sustituciones, productos
manuales y tamaños de pantalla distintos.

## Fuera del MVP local

- Cuenta y recuperación con Supabase Auth.
- Sincronización entre dispositivos.
- Compartir recetas con otras personas.
- Recomendaciones basadas en historial.
- Publicación en Google Play e iOS.

## Próximo bloque técnico recomendado

Después de validar manualmente la migración y permisos de notificaciones, crear la estrategia
de sincronización: `RemoteDataSource`, cola de cambios, usuario propietario,
política de conflictos y Row Level Security. No conectar Supabase directamente
a pantallas o ViewModels.

## Comandos de comprobación

```powershell
dart format lib test
flutter analyze
flutter test
flutter build apk --debug
```

