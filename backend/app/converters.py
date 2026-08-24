# -*- coding: utf-8 -*-
"""Conversion entre las estructuras internas (dict anidado, igual shape que
proyecto_coffea_hma/app/app.py) y los esquemas planos de la API."""
import numpy as np

from .models.curves import MODELOS
from .models.data import media_sd_por_dia
from .models.fitting import muestrear_curva


def datos_a_registros_largo(datos: dict) -> list:
    filas = []
    for variable, grupos in datos.items():
        for grupo, datos_dia in grupos.items():
            for dia, valores in datos_dia.items():
                for i, v in enumerate(valores, start=1):
                    filas.append({"variable": variable, "grupo": grupo, "dat": int(dia),
                                  "replica": i, "valor": round(float(v), 4)})
    return filas


def _limpiar_float(v):
    if v is None:
        return None
    v = float(v)
    return None if np.isnan(v) else v


def ajuste_a_schema(variable: str, grupo: str, modelo: str, res: dict, dia_min: float, dia_max: float) -> dict:
    """De un resultado interno (dict con params/pcov/r2/...) a un dict con el shape
    plano de AjusteResultado."""
    parametros = []
    curva = []
    residuos = []
    if res["params"] is not None:
        nombres_p = MODELOS[modelo]["nombres_param"]
        for i, nombre_p in enumerate(nombres_p):
            parametros.append({
                "nombre": nombre_p, "valor": float(res["params"][i]),
                "ci_bajo": float(res["ci_bajo"][i]), "ci_alto": float(res["ci_alto"][i]),
            })
        curva = muestrear_curva(MODELOS[modelo]["func"], res["params"], res["pcov"], dia_min, dia_max)
        for t, r in zip(res["t_flat"].tolist(), res["residuos"].tolist()):
            residuos.append({"dat": float(t), "residuo": float(r)})

    return {
        "variable": variable, "grupo": grupo, "modelo": modelo,
        "estado": res["estado"],
        "dias_disponibles": int(res["dias_disponibles"]),
        "dias_requeridos": int(res["dias_requeridos"]),
        "r2": _limpiar_float(res["r2"]), "rmse": _limpiar_float(res["rmse"]), "mae": _limpiar_float(res["mae"]),
        "parametros": parametros, "residuos": residuos, "curva": curva,
    }


def resultados_a_lista_plana(datos: dict, resultados: dict) -> list:
    """resultados[variable][grupo][modelo] -> lista plana de AjusteResultado (dicts).
    El rango de dias para muestrear la curva es la union de dias de ambos grupos de
    esa variable (igual que la seccion Resultados de app.py: dias_todos)."""
    salida = []
    for variable, por_grupo in resultados.items():
        dias_todos = sorted({d for grupo in datos[variable] for d in datos[variable][grupo].keys()})
        dia_min, dia_max = float(dias_todos[0]), float(dias_todos[-1])
        for grupo, por_modelo in por_grupo.items():
            for modelo, res in por_modelo.items():
                salida.append(ajuste_a_schema(variable, grupo, modelo, res, dia_min, dia_max))
    return salida


def lista_plana_a_resultados_anidados(lista: list) -> dict:
    """Inverso parcial de resultados_a_lista_plana: reconstruye el dict anidado
    resultados[variable][grupo][modelo] = {estado, params, pcov, r2, rmse, mae, ...}
    a partir del esquema plano que ya viajo por la API (params reconstruidos desde
    'parametros'; pcov no se reconstruye porque el reporte PDF no lo necesita, solo
    usa params para evaluar la curva en las graficas)."""
    resultados = {}
    for item in lista:
        item = item.model_dump() if hasattr(item, "model_dump") else item
        variable, grupo, modelo = item["variable"], item["grupo"], item["modelo"]
        params = np.array([p["valor"] for p in item["parametros"]]) if item["parametros"] else None
        resultados.setdefault(variable, {}).setdefault(grupo, {})[modelo] = {
            "estado": item["estado"],
            "params": params, "pcov": None,
            "r2": item["r2"], "rmse": item["rmse"], "mae": item["mae"],
            "dias_disponibles": item["dias_disponibles"], "dias_requeridos": item["dias_requeridos"],
        }
    return resultados
