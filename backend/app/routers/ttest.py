# -*- coding: utf-8 -*-
from fastapi import APIRouter, HTTPException

from ..models.data import largo_a_datos
from ..models.stats import prueba_t_independiente
from ..schemas import TTestRequest, TTestResponse

router = APIRouter(tags=["ttest"])


@router.post("/ttest", response_model=TTestResponse)
def ttest(body: TTestRequest):
    datos = largo_a_datos(body.datos)
    if body.variable not in datos:
        raise HTTPException(status_code=422, detail=f"No hay datos para la variable '{body.variable}'.")
    resultado = prueba_t_independiente(datos, body.variable, body.dia)
    if resultado is None:
        raise HTTPException(
            status_code=422,
            detail=f"No hay suficientes réplicas en el día {body.dia} para esta variable/grupo (se necesitan ≥2 por grupo).",
        )
    return TTestResponse(**resultado)
