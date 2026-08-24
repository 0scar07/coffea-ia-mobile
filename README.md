# Coffea IA — móvil

Repositorio **independiente** de `proyecto-coffea-hma` (la app Streamlit y su
despliegue en Streamlit Cloud). Este proyecto contiene el backend y la app móvil
nativa (Flutter) de "Coffea IA".

Ver el plan completo de arquitectura y el estimado de tiempo en la conversación de
Claude Code que originó este repo.

## Estado

- ✅ **Fase 1 — Backend FastAPI**: implementado y verificado contra el dataset real
  bundleado (Aguirre-Medina et al. 2023). Ver `backend/`.
- ✅ **Fase 2 — App móvil Flutter**: las 7 pantallas del diseño aprobado
  implementadas y conectadas al backend real. Ver `mobile/` y
  `mobile/PENDIENTES.md` para el detalle de pulido cosmético pospuesto.

## Backend

```bash
cd backend
python -m venv .venv
.venv/Scripts/activate   # o source .venv/bin/activate en macOS/Linux
pip install -r requirements.txt

# correr el servidor de desarrollo
uvicorn app.main:app --reload --port 8000
# docs interactivas en http://127.0.0.1:8000/docs

# correr los tests (validan el ajuste contra el dataset real bundleado)
pytest
```

### Endpoints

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

El backend es **sin estado**: el cliente (la app móvil) guarda su propio dataset y
resultados, y los reenvía en cada llamada.

## App móvil (Flutter)

Requiere el backend corriendo (ver arriba) — la app no tiene modo offline, ya que
el ajuste de curvas (`scipy.optimize.curve_fit`) solo vive en el servidor.

```bash
cd mobile
flutter pub get

# Web (la forma más rápida de probar en este dev machine)
flutter run -d chrome

# Android (emulador o dispositivo físico por USB)
flutter run -d <device-id>   # `flutter devices` para listarlos

# iOS (requiere macOS + Xcode)
flutter run -d <device-id>
```

### La URL del backend

`lib/data/api_client.dart` resuelve la URL automáticamente:
- **Web / desktop**: `http://127.0.0.1:8000`
- **Emulador Android**: `http://10.0.2.2:8000` (así es como el emulador ve el
  localhost de la máquina host)
- **Simulador iOS**: `http://127.0.0.1:8000` funciona directo

Para un **dispositivo físico** en la misma red Wi-Fi que tu computadora, el
backend necesita escuchar en todas las interfaces y hay que pasarle la IP de tu
máquina a la app:

```bash
# backend: escuchar en la red, no solo localhost
uvicorn app.main:app --host 0.0.0.0 --port 8000

# mobile: apuntar al backend por IP (reemplaza por la IP real de tu máquina)
flutter run -d <device-id> --dart-define=API_BASE_URL=http://192.168.1.50:8000
```

### Nota sobre `printing` (Pantalla 7 — Exportar reporte)

Si acabas de clonar el repo o agregaste una dependencia nueva y `Generar reporte
PDF` tira `MissingPluginException`, es un problema de registro de plugins
desactualizado — corre `flutter clean && flutter pub get` en `mobile/` y vuelve a
intentar. Ya nos pasó una vez durante el desarrollo (ver el commit de las
Pantallas 5-7); el flujo completo (llamada a `/report/pdf` + compartir/descargar
el PDF) está verificado funcionando después de ese fix.

### Tests

```bash
cd mobile
flutter analyze   # 0 issues
flutter test      # smoke test de la tab bar
```
