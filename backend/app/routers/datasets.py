# -*- coding: utf-8 -*-
import os

from fastapi import APIRouter, HTTPException, UploadFile, File
from fastapi.responses import Response

from ..models.data import (
    generar_datos, generar_plantilla_excel,
    cargar_datos_desde_archivo, advertir_dias_insuficientes,
)
from ..converters import datos_a_registros_largo
from ..schemas import DatasetResponse, SimulatedRequest

router = APIRouter(prefix="/datasets", tags=["datasets"])

_RUTA_DATOS_REALES = os.path.join(os.path.dirname(os.path.dirname(__file__)), "data", "datos_reales_coffea_2023.xlsx")
CITA_DATOS_REALES_DEFAULT = (
    "Aguirre-Medina, J. F.; Aguirre-Cadena, J. F.; Escobar-España, J. C.; López-González, J. L. (2023). "
    "Crecimiento de Coffea arabica L. cv Catimor biofertilizado con diversos aislamientos de hongos "
    "endomicorrízicos en vivero. Revista Fitotecnia Mexicana, 46(3), 273-281. DOI: 10.35196/rfm.2023.3.273"
)


@router.post("/simulated", response_model=DatasetResponse)
def datos_simulados(body: SimulatedRequest):
    import numpy as np
    semilla = body.semilla if body.semilla is not None else int(np.random.randint(1, 999_999))
    datos = generar_datos(semilla)
    return DatasetResponse(
        datos=datos_a_registros_largo(datos),
        fuente="simulado",
        cita="",
        avisos_dias_insuficientes=advertir_dias_insuficientes(datos),
    )


@router.get("/real/default", response_model=DatasetResponse)
def datos_reales_default():
    if not os.path.exists(_RUTA_DATOS_REALES):
        raise HTTPException(status_code=500, detail="No se encontró el dataset real bundleado en el servidor.")
    with open(_RUTA_DATOS_REALES, "rb") as f:
        contenido = f.read()
    datos, error = cargar_datos_desde_archivo(contenido, "datos_reales_coffea_2023.xlsx")
    if error:
        raise HTTPException(status_code=500, detail=f"El dataset real bundleado no se pudo leer: {error}")
    return DatasetResponse(
        datos=datos_a_registros_largo(datos),
        fuente="real",
        cita=CITA_DATOS_REALES_DEFAULT,
        avisos_dias_insuficientes=advertir_dias_insuficientes(datos),
    )


@router.post("/real/upload", response_model=DatasetResponse)
async def subir_datos_reales(archivo: UploadFile = File(...)):
    if not archivo.filename.lower().endswith((".csv", ".xlsx")):
        raise HTTPException(status_code=400, detail="Solo se admiten archivos .csv o .xlsx.")
    contenido = await archivo.read()
    datos, error = cargar_datos_desde_archivo(contenido, archivo.filename)
    if error:
        raise HTTPException(status_code=422, detail=error)
    return DatasetResponse(
        datos=datos_a_registros_largo(datos),
        fuente="real",
        cita="",
        avisos_dias_insuficientes=advertir_dias_insuficientes(datos),
    )


@router.get("/template")
def descargar_plantilla():
    contenido = generar_plantilla_excel()
    return Response(
        content=contenido,
        media_type="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
        headers={"Content-Disposition": "attachment; filename=plantilla_datos_coffea.xlsx"},
    )
