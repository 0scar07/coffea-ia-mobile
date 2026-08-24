# -*- coding: utf-8 -*-
from fastapi import APIRouter

from ..models.suggestions import generar_sugerencias
from ..schemas import SuggestionsResponse, FuenteDatos

router = APIRouter(tags=["suggestions"])


@router.get("/suggestions", response_model=SuggestionsResponse)
def sugerencias(fuente: FuenteDatos = "simulado"):
    return SuggestionsResponse(sugerencias=generar_sugerencias(fuente))
