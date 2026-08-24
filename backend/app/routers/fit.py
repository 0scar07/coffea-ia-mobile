# -*- coding: utf-8 -*-
from fastapi import APIRouter, HTTPException

from ..models.data import largo_a_datos
from ..models.fitting import ajustar_variable_grupo
from ..converters import resultados_a_lista_plana
from ..schemas import FitRequest, FitResponse

router = APIRouter(tags=["fit"])


@router.post("/fit", response_model=FitResponse)
def ajustar(body: FitRequest):
    datos = largo_a_datos(body.datos)

    faltantes = [v for v in body.variables if v not in datos]
    if faltantes:
        raise HTTPException(status_code=422, detail=f"No hay datos para las variables: {faltantes}")

    resultados = {}
    for variable in body.variables:
        resultados[variable] = {}
        for grupo, datos_dia in datos[variable].items():
            todos = ajustar_variable_grupo(datos_dia)
            resultados[variable][grupo] = {m: todos[m] for m in body.modelos}

    return FitResponse(resultados=resultados_a_lista_plana(datos, resultados))
