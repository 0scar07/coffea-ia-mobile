# -*- coding: utf-8 -*-
"""Coffea IA — backend FastAPI.

Servicio delgado y sin estado: expone la logica de ajuste de curvas de
proyecto_coffea_hma/app/app.py como endpoints HTTP para que la app movil (Flutter)
la consuma. El cliente conserva su propio estado (dataset activo, ultimos resultados)
y lo reenvia en cada llamada — no hay sesion de servidor."""
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from .routers import datasets, fit, ttest, suggestions, report

app = FastAPI(
    title="Coffea IA API",
    description="Ajuste de modelos de crecimiento (Exponencial, Logístico, Gompertz) para Coffea arabica -M vs +M.",
    version="0.1.0",
)

# Desarrollo: abierto a cualquier origen (la app movil no corre en un navegador con
# origen fijo). Restringir esto es candidato a ajustarse antes de producción.
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(datasets.router)
app.include_router(fit.router)
app.include_router(ttest.router)
app.include_router(suggestions.router)
app.include_router(report.router)


@app.get("/health")
def health():
    return {"status": "ok"}
