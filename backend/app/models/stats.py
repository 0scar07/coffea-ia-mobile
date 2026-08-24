# -*- coding: utf-8 -*-
"""Prueba t independiente (Welch). Portado de proyecto_coffea_hma/app/app.py
(prueba_t_independiente)."""
import numpy as np
from scipy.stats import ttest_ind


def prueba_t_independiente(datos: dict, variable: str, dia: int):
    """Prueba t de dos muestras independientes (Welch) entre -M y +M en un dia
    concreto, usando las replicas reales de ese dia. Devuelve None si no hay
    suficientes replicas (nunca inventa un resultado)."""
    y_control = np.asarray(datos[variable]["-M"].get(dia, []))
    y_tratado = np.asarray(datos[variable]["+M"].get(dia, []))
    if len(y_control) < 2 or len(y_tratado) < 2:
        return None
    estadistico, valor_p = ttest_ind(y_tratado, y_control, equal_var=False)
    return {
        "t": float(estadistico), "p": float(valor_p), "significativo": bool(valor_p < 0.05),
        "media_control": float(np.mean(y_control)), "sd_control": float(np.std(y_control, ddof=1)),
        "media_tratado": float(np.mean(y_tratado)), "sd_tratado": float(np.std(y_tratado, ddof=1)),
        "n_control": int(len(y_control)), "n_tratado": int(len(y_tratado)),
    }
