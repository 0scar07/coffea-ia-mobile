# -*- coding: utf-8 -*-
"""Contratos Pydantic de la API. `datos` viaja siempre en formato largo (una fila por
variable/grupo/dia/replica) porque es el mismo formato que ya usa la app Streamlit
para la plantilla Excel y la carga de datos reales del usuario."""
from typing import List, Literal, Optional

from pydantic import BaseModel, Field

Variable = str
Grupo = Literal["-M", "+M"]
NombreModelo = Literal["Exponencial", "Logístico", "Gompertz"]
Estado = Literal["ok", "insuficiente", "no_convergio"]
FuenteDatos = Literal["simulado", "real"]


class RegistroLargo(BaseModel):
    variable: Variable
    grupo: Grupo
    dat: int = Field(ge=0)
    replica: int = Field(ge=1)
    valor: float


class DatasetResponse(BaseModel):
    datos: List[RegistroLargo]
    fuente: FuenteDatos
    cita: str = ""
    avisos_dias_insuficientes: List[dict] = []


class SimulatedRequest(BaseModel):
    semilla: Optional[int] = None


class FitRequest(BaseModel):
    datos: List[RegistroLargo]
    variables: List[Variable]
    modelos: List[NombreModelo] = ["Exponencial", "Logístico", "Gompertz"]


class CurvaPunto(BaseModel):
    t: float
    y: float
    ci_bajo: Optional[float] = None
    ci_alto: Optional[float] = None


class ParametroResultado(BaseModel):
    nombre: str
    valor: float
    ci_bajo: float
    ci_alto: float


class ResiduoPunto(BaseModel):
    dat: float
    residuo: float


class AjusteResultado(BaseModel):
    variable: Variable
    grupo: Grupo
    modelo: NombreModelo
    estado: Estado
    dias_disponibles: int
    dias_requeridos: int
    r2: Optional[float] = None
    rmse: Optional[float] = None
    mae: Optional[float] = None
    parametros: List[ParametroResultado] = []
    residuos: List[ResiduoPunto] = []
    curva: List[CurvaPunto] = []


class FitResponse(BaseModel):
    resultados: List[AjusteResultado]


class TTestRequest(BaseModel):
    datos: List[RegistroLargo]
    variable: Variable
    dia: int


class TTestResponse(BaseModel):
    t: float
    p: float
    significativo: bool
    media_control: float
    sd_control: float
    media_tratado: float
    sd_tratado: float
    n_control: int
    n_tratado: int


class SuggestionsResponse(BaseModel):
    sugerencias: List[str]


class ReportRequest(BaseModel):
    datos: List[RegistroLargo]
    resultados: List[AjusteResultado]
    variables: List[Variable]
    modelos: List[NombreModelo]
    fuente: FuenteDatos
    etiqueta_lote: str
    cita: str = ""
