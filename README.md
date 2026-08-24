# Coffea IA — móvil

Repositorio **independiente** de `proyecto-coffea-hma` (la app Streamlit y su
despliegue en Streamlit Cloud). Este proyecto contiene el backend y, más adelante,
la app móvil nativa de "Coffea IA".

Ver el plan completo de arquitectura y el estimado de tiempo en la conversación de
Claude Code que originó este repo, o en `docs/plan.md` (pendiente de copiar aquí si
se quiere versionarlo).

## Estado

- ✅ **Fase 1 — Backend FastAPI**: implementado y verificado contra el dataset real
  bundleado (Aguirre-Medina et al. 2023). Ver `backend/`.
- ⏳ **Fase 2 — App móvil Flutter**: pendiente.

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
