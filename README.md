# Coffea IA — móvil

![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)
![Backend](https://img.shields.io/badge/backend-FastAPI-009688)
![App](https://img.shields.io/badge/app-Flutter-02569B)

App móvil nativa (Android/iOS) para analizar el efecto de la inoculación con
hongos micorrízicos arbusculares (*Rhizophagus intraradices*) sobre el
crecimiento de **Coffea arabica**, ajustando tres modelos de curva de
crecimiento (Exponencial, Logístico, Gompertz) por mínimos cuadrados no
lineales sobre datos reales de vivero.

## Contexto

Este proyecto es la **versión móvil independiente** de "Coffea IA", desarrollada
como parte de un proyecto de tesis de agronomía. La versión original — una app
web construida con Streamlit — vive en un **repositorio completamente separado**
y está desplegada en Streamlit Cloud; este repo no tiene ninguna relación de
código, historial ni despliegue con aquel.

La app compara plantas de café **control (`-M`, sin inocular)** contra plantas
**tratadas (`+M`, inoculadas)**, replicando en una interfaz nativa el análisis
estadístico y de ajuste de curvas de la versión web, pero pensado desde cero
para uso en campo/vivero desde un teléfono.

## Arquitectura

Dos partes independientes en el mismo repo: un backend Python que concentra
toda la lógica numérica, y una app Flutter que consume esa API y no hace
ningún cálculo estadístico por su cuenta.

```mermaid
flowchart LR
    subgraph mobile["App móvil (Flutter)"]
        UI["7 pantallas<br/>(Riverpod + CustomPainter)"]
    end
    subgraph backend["Backend (FastAPI)"]
        API["Endpoints REST<br/>sin estado"]
        LOGIC["scipy.optimize.curve_fit<br/>prueba t de Welch<br/>generación de PDF"]
    end
    DATA[("Dataset real<br/>Aguirre-Medina et al. 2023")]

    UI -- "HTTP / JSON" --> API
    API --> LOGIC
    LOGIC --> DATA
```

- **Backend — `backend/`** (FastAPI, sin estado): expone el ajuste de curvas,
  la prueba t y la generación de PDF como endpoints REST. El cliente reenvía su
  propio dataset y resultados en cada llamada; el servidor no guarda sesión.
- **App móvil — `mobile/`** (Flutter + Riverpod): un `WorkspaceController`
  compartido hace de estado global (dataset activo, variables/modelos
  seleccionados, último ajuste), y cada pantalla es una vista sobre ese estado.
  Las gráficas (curvas ajustadas, banda de confianza, residuos) están dibujadas
  a mano con `CustomPainter`, no con un chart library genérico, para igualar el
  diseño aprobado.

## Pantallas

| # | Pantalla | Qué hace |
|---|---|---|
| 1 | **Inicio** | Dashboard: hallazgo principal (variable con mayor diferencia % entre grupos, priorizando significancia estadística) y tabla de mejor ajuste por variable |
| 2 | **Datos y configuración** | Elegir fuente de datos (real/simulada o Excel/CSV propio), qué variables y modelos incluir, y ejecutar el ajuste |
| 3 | **Resultados de ajuste** | Curva ajustada por variable (−M vs +M) con banda de confianza 95% y puntos observados, más tabla comparativa de los 3 modelos |
| 4 | **Estadística · prueba t** | Prueba t de Welch entre −M y +M para la variable/día elegidos, con barra visual del valor p contra el umbral 0.05 |
| 5 | **Residuos** | Dispersión observado − predicho por réplica, más una lectura heurística de posible patrón sistemático |
| 6 | **Discusión y conclusiones** | Interpretación por variable (mejor modelo, % de diferencia, significancia) más sugerencias de mejora |
| 7 | **Exportar reporte** | Genera y comparte/descarga un PDF con metodología, tablas y gráficas del ajuste actual |

Las pantallas 5-7 viven bajo el destino **"Más"** de la barra de navegación.

## Cómo correrlo localmente

### Backend

```bash
cd backend
python -m venv .venv
.venv/Scripts/activate   # o source .venv/bin/activate en macOS/Linux
pip install -r requirements.txt

uvicorn app.main:app --reload --port 8000
# docs interactivas en http://127.0.0.1:8000/docs

pytest   # valida el ajuste contra el dataset real bundleado
```

<details>
<summary>Endpoints disponibles</summary>

| Endpoint | Método | Descripción |
|---|---|---|
| `/datasets/simulated` | POST | Genera un lote de datos simulados |
| `/datasets/real/default` | GET | Dataset real bundleado (Aguirre-Medina et al. 2023) |
| `/datasets/real/upload` | POST (multipart) | Sube y valida un Excel/CSV propio |
| `/datasets/template` | GET | Descarga la plantilla Excel |
| `/fit` | POST | Ajusta Exponencial/Logístico/Gompertz, devuelve métricas + curva muestreada |
| `/ttest` | POST | Prueba t de Welch entre -M y +M para un día dado |
| `/suggestions` | GET | Lista de sugerencias de mejora |
| `/report/pdf` | POST | Genera el reporte PDF |

</details>

### App móvil (Flutter)

Requiere el backend corriendo — la app no tiene modo offline, ya que el ajuste
de curvas (`scipy.optimize.curve_fit`) solo vive en el servidor.

```bash
cd mobile
flutter pub get

flutter run -d chrome          # web, la forma más rápida de probar
flutter run -d <device-id>     # Android/iOS -- `flutter devices` para listarlos
```

`lib/data/api_client.dart` resuelve la URL del backend automáticamente
(`127.0.0.1:8000` en web/desktop, `10.0.2.2:8000` en el emulador Android). Para
un **dispositivo físico** en la misma red Wi-Fi:

```bash
# backend: escuchar en la red, no solo localhost
uvicorn app.main:app --host 0.0.0.0 --port 8000

# mobile: apuntar al backend por IP (reemplaza por la IP real de tu máquina)
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.50:8000
```

### Generar el .apk

```bash
cd mobile
flutter build apk --dart-define=API_BASE_URL=http://TU_IP_LOCAL:8000
```

El APK queda en `mobile/build/app/outputs/flutter-apk/app-release.apk`. No se
versiona en el repo (es un artefacto compilado, no código fuente) — se genera
localmente cada vez que se necesita.

> Si es el primer build de Android en tu máquina y `flutter doctor` marca
> componentes faltantes (NDK, una `Android SDK Platform`, CMake), Gradle los
> descarga e instala solo la primera vez — puede tardar bastante (build
> observado: ~25 min) mientras se descarga el NDK (~2GB). No interrumpas el
> proceso: si se corta a la mitad, la instalación queda corrupta y hay que
> borrar `<sdk>/ndk/<version>/` y reintentar desde cero.

### Tests

```bash
cd mobile
flutter analyze   # 0 issues
flutter test      # smoke test de la tab bar
```

## Estado del proyecto

- ✅ **Backend FastAPI** — completo, verificado contra el dataset real.
- ✅ **App móvil Flutter** — las 7 pantallas del diseño aprobado, implementadas
  y conectadas al backend real de punta a punta.

**Pendientes cosméticos conocidos** (no bloquean el uso, ver
`mobile/PENDIENTES.md`):
1. El link "Tabla" en la pantalla de Resultados es decorativo — no tiene una
   vista alterna de solo-tabla todavía.
2. La gráfica de curvas no tiene tooltip interactivo al tocar un punto/día.
3. El formato de decimales del eje Y es ligeramente inconsistente entre los 3
   ticks mostrados (varía por magnitud individual en vez de por el rango
   completo).

## Fuente de datos

Los datos reales bundleados (`backend/app/data/datos_reales_coffea_2023.xlsx`)
provienen de:

> Aguirre-Medina, J. F.; Aguirre-Cadena, J. F.; Escobar-España, J. C.;
> López-González, J. L. (2023). Crecimiento de *Coffea arabica* L. cv Catimor
> biofertilizado con diversos aislamientos de hongos endomicorrízicos en
> vivero. *Revista Fitotecnia Mexicana*, 46(3), 273-281.
> DOI: [10.35196/rfm.2023.3.273](https://doi.org/10.35196/rfm.2023.3.273)

Cuadro 2 del paper: altura, área foliar, biomasa total y número de hojas en 4
momentos de muestreo (28, 56, 84 y 112 días después del trasplante), 5
réplicas por grupo y día.

## Créditos

Richard Montez, Diego Barrios, Santiago Uribe, Oscar Llanos.

## Licencia

MIT — ver [LICENSE](LICENSE).
