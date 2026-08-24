# -*- coding: utf-8 -*-
"""Verifica el ajuste sobre el dataset real bundleado (Aguirre-Medina et al. 2023).
No compara contra la app Streamlit directamente (viven en repos separados a
propósito), pero corre la misma logica portada y valida invariantes: estados
validos, R2 en rango, y que las combinaciones con menos dias que parametros queden
marcadas 'insuficiente' (nunca inventadas)."""
import os

import numpy as np

from app.models.data import cargar_datos_desde_archivo
from app.models.fitting import ajustar_todos_los_modelos
from app.models.curves import MODELOS

RUTA_EXCEL = os.path.join(os.path.dirname(os.path.dirname(__file__)), "app", "data", "datos_reales_coffea_2023.xlsx")


def _cargar_datos_reales():
    with open(RUTA_EXCEL, "rb") as f:
        contenido = f.read()
    datos, error = cargar_datos_desde_archivo(contenido, "datos_reales_coffea_2023.xlsx")
    assert error is None, error
    return datos


def test_dataset_real_carga_4_variables_2_grupos_4_dias():
    datos = _cargar_datos_reales()
    assert set(datos.keys()) == {"altura", "biomasa", "area_foliar", "hojas"}
    for variable in datos:
        assert set(datos[variable].keys()) == {"-M", "+M"}
        for grupo in datos[variable]:
            assert set(datos[variable][grupo].keys()) == {28, 56, 84, 112}
            for dia, valores in datos[variable][grupo].items():
                assert len(valores) == 5


def test_ajuste_estados_validos_y_r2_en_rango():
    datos = _cargar_datos_reales()
    resultados = ajustar_todos_los_modelos(datos)
    for variable, por_grupo in resultados.items():
        for grupo, por_modelo in por_grupo.items():
            for nombre_modelo, res in por_modelo.items():
                assert res["estado"] in ("ok", "insuficiente", "no_convergio")
                n_params = len(MODELOS[nombre_modelo]["nombres_param"])
                dias_unicos = len(datos[variable][grupo])
                if dias_unicos < n_params:
                    assert res["estado"] == "insuficiente"
                if res["estado"] == "ok":
                    assert res["params"] is not None
                    assert -1e6 < res["r2"] <= 1.0  # R2 puede ser negativo si el ajuste es peor que la media
                    assert not np.isnan(res["rmse"])
                if res["estado"] in ("insuficiente", "no_convergio"):
                    assert res["params"] is None


def test_4_dias_alcanza_para_los_3_modelos():
    """Con 4 dias distintos de muestreo (28/56/84/112), los 3 modelos (que
    necesitan como maximo 3 parametros) deben poder intentarse -- ninguno debe
    quedar en 'insuficiente' para este dataset."""
    datos = _cargar_datos_reales()
    resultados = ajustar_todos_los_modelos(datos)
    for variable, por_grupo in resultados.items():
        for grupo, por_modelo in por_grupo.items():
            for nombre_modelo, res in por_modelo.items():
                assert res["estado"] != "insuficiente", f"{variable}/{grupo}/{nombre_modelo} marcado insuficiente con 4 dias"
