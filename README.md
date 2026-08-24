# Coffea IA — móvil

![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)
![Flutter](https://img.shields.io/badge/Flutter-3.35-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.9-0175C2?logo=dart&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white)
![Python](https://img.shields.io/badge/Python-3.11-3776AB?logo=python&logoColor=white)
![Platform](https://img.shields.io/badge/platform-Android%20%7C%20iOS-lightgrey)

App móvil nativa (Android/iOS) para analizar el efecto de la inoculación con
hongos micorrízicos arbusculares (*Rhizophagus intraradices*) sobre el
crecimiento de **Coffea arabica**, ajustando tres modelos de curva de
crecimiento (Exponencial, Logístico, Gompertz) por mínimos cuadrados no
lineales sobre datos reales de vivero.

**Topics:** `flutter` `fastapi` `mobile-app` `android` `ios` `agronomy`
`coffee` `data-science` `curve-fitting` `scientific-computing`
`thesis-project` `riverpod`

## Índice

- [Contexto](#contexto)
- [Capturas de pantalla](#capturas-de-pantalla)
- [Arquitectura](#arquitectura)
- [Estructura del repositorio](#estructura-del-repositorio)
- [Pantallas](#pantallas)
- [Cómo correrlo localmente](#cómo-correrlo-localmente)
- [Generar el .apk](#generar-el-apk)
- [Solución de problemas](#solución-de-problemas)
- [Estado del proyecto](#estado-del-proyecto)
- [Fuente de datos](#fuente-de-datos)
- [Créditos](#créditos)
- [Licencia](#licencia)

## Contexto

Este proyecto es la **versión móvil independiente** de "Coffea IA", desarrollada
como parte de un proyecto de tesis de agronomía. La versión original — una app
web construida con Streamlit — vive en un **repositorio completamente separado**
y está desplegada en Streamlit Cloud; este repo no tiene ninguna relación de
código, historial ni despliegue con aquel.

La app compara plantas de café **control (`-M`, sin inocular)** contra plantas
**tratadas (`+M`, inoculadas)**, replicando en una interfaz nativa el análisis
estadístico y de ajuste de curvas de la versión web, pero pensado desde cero
para uso en campo/vivero desde un teléfono, no como un envoltorio (*wrapper*)
de la app web.

## Capturas de pantalla

Todas tomadas contra el backend real, con el dataset de Aguirre-Medina et al.
(2023) — nada de lo que se ve abajo está simulado ni maquetado a mano.

<table>
<tr>
<td align="center" width="25%">
<img src="docs/screenshots/01-inicio.png" width="200"/><br/>
<b>1. Inicio</b><br/>
<sub>Hallazgo principal + mejor ajuste por variable</sub>
</td>
<td align="center" width="25%">
<img src="docs/screenshots/02-datos.png" width="200"/><br/>
<b>2. Datos y configuración</b><br/>
<sub>Fuente de datos, variables y modelos</sub>
</td>
<td align="center" width="25%">
<img src="docs/screenshots/03-resultados.png" width="200"/><br/>
<b>3. Resultados de ajuste</b><br/>
<sub>Curva + banda de confianza 95%</sub>
</td>
<td align="center" width="25%">
<img src="docs/screenshots/04-estadistica.png" width="200"/><br/>
<b>4. Estadística · prueba t</b><br/>
<sub>Welch t-test con barra visual del p-valor</sub>
</td>
</tr>
<tr>
<td align="center" width="25%">
<img src="docs/screenshots/05-residuos.png" width="200"/><br/>
<b>5. Residuos</b><br/>
<sub>Observado − predicho por réplica</sub>
</td>
<td align="center" width="25%">
<img src="docs/screenshots/06-conclusiones.png" width="200"/><br/>
<b>6. Conclusiones</b><br/>
<sub>Interpretación por variable + sugerencias</sub>
</td>
<td align="center" width="25%">
<img src="docs/screenshots/07-exportar.png" width="200"/><br/>
<b>7. Exportar reporte</b><br/>
<sub>PDF generado y listo para compartir</sub>
</td>
<td></td>
</tr>
</table>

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

### Construido con

| Backend | App móvil |
|---|---|
| [FastAPI](https://fastapi.tiangolo.com/) | [Flutter](https://flutter.dev/) 3.35 |
| [scipy](https://scipy.org/) (`curve_fit`, `ttest_ind`) | [flutter_riverpod](https://riverpod.dev/) — estado |
| [pandas](https://pandas.pydata.org/) / [openpyxl](https://openpyxl.readthedocs.io/) | [http](https://pub.dev/packages/http) — cliente REST |
| [fpdf2](https://pyfpdf.github.io/fPDF2/) — generación de PDF | [file_picker](https://pub.dev/packages/file_picker) — subir Excel/CSV |
| [plotly](https://plotly.com/python/) + [kaleido](https://github.com/plotly/Kaleido) — gráficas del PDF | [printing](https://pub.dev/packages/printing) — compartir/descargar PDF |
| [pytest](https://docs.pytest.org/) | fuentes empaquetadas localmente (ver nota abajo) |

> Nota: aunque el proyecto empezó usando el paquete `google_fonts`, las
> tipografías (Newsreader, IBM Plex Sans) se empaquetaron como assets locales
> para que la app funcione sin conexión — ver `mobile/assets/fonts/`.

## Estructura del repositorio

```
coffea-ia-mobile/
├── backend/                  # FastAPI, sin estado
│   ├── app/
│   │   ├── models/           # modelos de curva, ajuste, estadistica, reporte
│   │   ├── routers/          # endpoints REST
│   │   └── data/             # dataset real bundleado (Aguirre-Medina et al.)
│   └── tests/                # valida el ajuste contra el dataset real
├── mobile/                   # Flutter (Android/iOS/web)
│   ├── lib/
│   │   ├── data/             # ApiClient + modelos de datos
│   │   ├── state/            # WorkspaceController (Riverpod)
│   │   ├── features/         # una carpeta por pantalla
│   │   └── theme/            # tokens de diseño (colores, tipografía)
│   ├── assets/fonts/         # Newsreader + IBM Plex Sans (locales)
│   └── PENDIENTES.md         # pulido cosmético pospuesto
├── docs/screenshots/         # capturas usadas en este README
└── README.md
```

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
localmente cada vez que se necesita. Se puede instalar encima de una versión
anterior sin desinstalar (mismo `applicationId`).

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

## Solución de problemas

<details>
<summary><b>La app instalada dice "No se pudo conectar con el backend" aunque el navegador del celular sí carga la API</b></summary>

Casi seguro es **cleartext traffic bloqueado**: desde Android 9 (API 28), el
sistema bloquea por defecto cualquier tráfico HTTP sin cifrar iniciado por una
app (el navegador del sistema no tiene esa restricción, por eso `/docs` carga
bien ahí pero la app falla en silencio). Como este backend corre en HTTP plano
en la red local, `mobile/android/app/src/main/AndroidManifest.xml` necesita:

```xml
<application
    android:usesCleartextTraffic="true"
    android:networkSecurityConfig="@xml/network_security_config">
```

con `mobile/android/app/src/main/res/xml/network_security_config.xml`:

```xml
<network-security-config>
    <base-config cleartextTrafficPermitted="true" />
</network-security-config>
```

(y el equivalente en iOS: `NSAppTransportSecurity` / `NSAllowsArbitraryLoads`
en `Info.plist`). Esto ya está aplicado en este repo — si lo ves fallar en un
fork o después de tocar el manifest, verifica que ambos archivos sigan ahí.

Para verificar que un `.apk` concreto realmente trae el fix, sin reinstalar a
ciegas:

```bash
AAPT2=$ANDROID_HOME/build-tools/<version>/aapt2
$AAPT2 dump xmltree app-release.apk --file AndroidManifest.xml | grep -i cleartext
```
</details>

<details>
<summary><b>No estoy seguro de qué URL quedó compilada en un .apk que ya generé</b></summary>

`--dart-define` se hornea en el binario AOT (`libapp.so`), no queda en ningún
archivo de config aparte. Para confirmar el valor real sin volver a compilar:

```bash
unzip -p app-release.apk lib/arm64-v8a/libapp.so | strings | grep -A1 "http://"
```

(en Windows sin `strings` disponible, un `grep`/búsqueda binaria simple sobre
los bytes del archivo funciona igual de bien).
</details>

<details>
<summary><b>Error XML: "La cadena -- no está permitida en los comentarios"</b></summary>

XML no permite la secuencia `--` dentro de un `<!-- comentario -->`, en
ningún lado del texto. Si editas `AndroidManifest.xml`, `Info.plist` o
`network_security_config.xml` y agregas comentarios explicando algo, usa `:`
o `—` (guion largo) en vez de `--` como separador.
</details>

<details>
<summary><b>Build de Android atascado / muy lento la primera vez</b></summary>

Ver la nota en [Generar el .apk](#generar-el-apk) — es normal que el primer
build descargue NDK + una Android SDK Platform + CMake (varios GB en total).
Antes de asumir que está colgado, confirma que sigue avanzando: revisa si el
proceso `java` (Gradle) sigue consumiendo CPU/memoria creciente, o si hay una
conexión de red activa hacia `dl.google.com`. **No mates el proceso** a mitad
de una descarga del NDK — deja una instalación corrupta que hay que borrar
manualmente (`<sdk>/ndk/<version>/`) antes de reintentar.
</details>

## Estado del proyecto

- ✅ **Backend FastAPI** — completo, verificado contra el dataset real.
- ✅ **App móvil Flutter** — las 7 pantallas del diseño aprobado, implementadas
  y conectadas al backend real de punta a punta, incluyendo generación/
  descarga de PDF verificada en un `.apk` real sobre un dispositivo físico.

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
