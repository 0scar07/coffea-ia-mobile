# -*- coding: utf-8 -*-
"""Ajuste de curvas por minimos cuadrados no lineales. Portado de
proyecto_coffea_hma/app/app.py (ajustar_todos_los_modelos y calcular_banda_confianza).

Regla que se preserva literal: si faltan dias distintos para identificar un modelo,
el resultado es "insuficiente" (nunca se ajusta). Si scipy no converge (RuntimeError),
el resultado es "no_convergio". Nunca se inventa un resultado en ninguno de los dos
casos."""
import numpy as np
from scipy.optimize import curve_fit
from scipy.stats import t as t_dist

from .curves import MODELOS, P0_INICIAL
from .data import flatten_replicas, media_sd_por_dia, dias_disponibles


def calcular_r2(y_obs, y_pred):
    ss_res = np.sum((y_obs - y_pred) ** 2)
    ss_tot = np.sum((y_obs - np.mean(y_obs)) ** 2)
    return 1 - ss_res / ss_tot if ss_tot > 0 else np.nan


def calcular_rmse(y_obs, y_pred):
    return np.sqrt(np.mean((y_obs - y_pred) ** 2))


def calcular_mae(y_obs, y_pred):
    return np.mean(np.abs(y_obs - y_pred))


def calcular_banda_confianza(func, popt, pcov, t_eval, n_muestras=400, semilla_mc=7):
    if popt is None or pcov is None or np.any(np.isnan(pcov)):
        return None, None
    rng = np.random.default_rng(semilla_mc)
    try:
        muestras = rng.multivariate_normal(popt, pcov, size=n_muestras)
    except np.linalg.LinAlgError:
        return None, None
    curvas = np.array([func(t_eval, *m) for m in muestras])
    banda_baja = np.nanpercentile(curvas, 2.5, axis=0)
    banda_alta = np.nanpercentile(curvas, 97.5, axis=0)
    return banda_baja, banda_alta


def ajustar_variable_grupo(datos_dia: dict) -> dict:
    """Ajusta los 3 modelos para un (variable, grupo) dado. Devuelve
    {nombre_modelo: resultado} con el mismo shape que app.py."""
    resultados = {}
    t_flat, y_flat = flatten_replicas(datos_dia)
    _, medias_dia, _, _ = media_sd_por_dia(datos_dia)
    dias_unicos = len(set(t_flat.tolist()))

    for nombre_modelo, info in MODELOS.items():
        func = info["func"]
        n_params = len(info["nombres_param"])
        if dias_unicos < n_params:
            resultados[nombre_modelo] = {
                "estado": "insuficiente",
                "params": None, "pcov": None, "r2": None, "rmse": None, "mae": None,
                "error_std": None, "ci_bajo": None, "ci_alto": None,
                "residuos": None, "t_flat": t_flat,
                "dias_disponibles": dias_unicos, "dias_requeridos": n_params,
            }
            continue
        p0 = P0_INICIAL[nombre_modelo](medias_dia)
        try:
            popt, pcov = curve_fit(func, t_flat, y_flat, p0=p0, maxfev=20000)
            y_pred_flat = func(t_flat, *popt)
            r2 = calcular_r2(y_flat, y_pred_flat)
            rmse = calcular_rmse(y_flat, y_pred_flat)
            mae = calcular_mae(y_flat, y_pred_flat)
            n = len(y_flat)
            gl = max(n - n_params, 1)
            error_std = np.sqrt(np.diag(pcov))
            t_critico = t_dist.ppf(0.975, gl)
            ci_bajo = popt - t_critico * error_std
            ci_alto = popt + t_critico * error_std
            residuos = y_flat - y_pred_flat
            estado = "ok"
        except RuntimeError:
            popt, pcov, r2, rmse, mae = None, None, np.nan, np.nan, np.nan
            error_std = ci_bajo = ci_alto = residuos = None
            estado = "no_convergio"

        resultados[nombre_modelo] = {
            "estado": estado,
            "params": popt, "pcov": pcov, "r2": r2, "rmse": rmse, "mae": mae,
            "error_std": error_std, "ci_bajo": ci_bajo, "ci_alto": ci_alto,
            "residuos": residuos, "t_flat": t_flat,
            "dias_disponibles": dias_unicos, "dias_requeridos": n_params,
        }
    return resultados


def ajustar_todos_los_modelos(datos: dict) -> dict:
    """datos: DATOS[variable][grupo][dia] = array. Devuelve
    resultados[variable][grupo][modelo] = {...}, igual shape que app.py."""
    resultados = {}
    for variable, grupos in datos.items():
        resultados[variable] = {}
        for grupo, datos_dia in grupos.items():
            resultados[variable][grupo] = ajustar_variable_grupo(datos_dia)
    return resultados


def muestrear_curva(func, popt, pcov, dia_min: float, dia_max: float, n_puntos: int = 60):
    """Puntos (t, y, ci_bajo, ci_alto) ya evaluados, listos para que el cliente
    solo dibuje -- evita reimplementar curve_fit / Monte Carlo en el cliente."""
    t_fino = np.linspace(dia_min, dia_max, n_puntos)
    y_fino = func(t_fino, *popt)
    banda_baja, banda_alta = calcular_banda_confianza(func, popt, pcov, t_fino)
    puntos = []
    for i, t in enumerate(t_fino):
        puntos.append({
            "t": float(t), "y": float(y_fino[i]),
            "ci_bajo": float(banda_baja[i]) if banda_baja is not None else None,
            "ci_alto": float(banda_alta[i]) if banda_alta is not None else None,
        })
    return puntos
