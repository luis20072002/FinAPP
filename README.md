# FinAPP

App personal de finanzas para Android. **100 % offline**: sin nube, sin cuentas, sin anuncios; todos los datos viven en una base SQLite dentro del teléfono.

- Una sola bolsa de dinero, solo **COP** (sin decimales), interfaz solo en **español**, tema **oscuro**.
- Movimientos (ingresos/gastos) con categorías editables.
- Metas de ahorro / bolsillos con analítica (ritmo, requerido por día/semana/mes, adelantado/atrasado, fecha proyectada).
- Gastos recurrentes mensuales que **tú confirmas** desde la sección de notificaciones internas (sin push).
- Informes con rango de tiempo configurable: dona por categoría, ingresos vs. gastos por mes, balance acumulado, top de gastos y progreso de metas.

## Cómo correrla

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs   # genera lib/data/database.g.dart
flutter run          # con un dispositivo/emulador Android conectado
```

Para instalar el APK en el teléfono:

```bash
flutter build apk --release
# queda en build/app/outputs/flutter-apk/app-release.apk
```

Tests y análisis estático:

```bash
flutter test
flutter analyze
```

En **Más → Cargar datos de ejemplo** se insertan ~4 meses de movimientos, metas y recurrentes para probar los gráficos de inmediato; **Más → Borrar todos los datos** deja la app como recién instalada.

## Decisiones técnicas

| Tema | Decisión | Por qué |
|------|----------|---------|
| Base de datos | **drift** (SQLite) | Consultas tipadas verificadas en compilación y *streams* reactivos: la UI entera se actualiza sola cuando cambia un dato. Frente a `sqflite` elimina SQL en strings y el refresco manual. |
| Gestión de estado | **Riverpod** | Los `StreamProvider` conectan directo con los streams de drift; providers derivados calculan totales/agregados sin estado duplicado. |
| Gráficos | **fl_chart** | Dona, barras agrupadas y línea. El top de categorías y el progreso de metas usan barras propias (mejor legibilidad de etiquetas). |
| Moneda | Enteros COP | Nunca `double` para dinero. Formato `$ 1.250.000` con `intl` y locale `es_CO`. |
| Fechas | `INTEGER` epoch (mapeo por defecto de drift), normalizadas a medianoche | Livianas y ordenables; índices en `date` y `categoryId`, que son las columnas por las que se filtra. |
| Recurrentes | `lastConfirmedMonth` como índice de mes (`año*12+mes−1`) | Un solo entero por recurrente basta para saber qué períodos están pendientes; los meses cortos ajustan el día de cobro al último día. |
| Metas | Contador simbólico | Los aportes no tocan el balance general; retiros = aportes negativos. |

## Estructura

```
lib/
├── core/           # formato COP/fechas, catálogo de íconos y colores
├── domain/         # lógica pura y testeable: rangos, analítica de metas,
│                   # pendientes de recurrentes, agregaciones de informes
├── data/           # esquema drift, repositorios, seed y datos de ejemplo
└── presentation/   # tema oscuro M3, providers Riverpod, widgets y pantallas
    └── screens/    # inicio, movimientos, informes, metas, categorías,
                    # recurrentes, notificaciones, más
```

Los cálculos no obvios (plan lineal de metas, proyección de finalización, períodos pendientes de recurrentes) están comentados en `lib/domain/` y cubiertos por los tests de `test/`.
