# -*- coding: utf-8 -*-
"""Generacion, formato y validacion de datos. Portado de proyecto_coffea_hma/app/app.py
(seccion 2 y 2b), sin las llamadas a st.cache_data / st.warning (esas son de interfaz)."""
import io

import numpy as np
import pandas as pd

from .curves import MODELOS, GRUPOS_VALIDOS, VARIABLES_VALIDAS, N_REPLICAS, modelo_logistico, modelo_gompertz

DIAS = np.arange(0, 121, 10)


def generar_datos(semilla: int) -> dict:
    """DATOS[variable][grupo][dia] = np.array de replicas."""
    rng = np.random.default_rng(semilla)

    def simular(func, params_reales, ruido_rel):
        y_medio = func(DIAS, *params_reales)
        datos_dia = {}
        for i, dia in enumerate(DIAS):
            ruido = rng.normal(1.0, ruido_rel, size=N_REPLICAS)
            datos_dia[int(dia)] = np.clip(y_medio[i] * ruido, 0.01, None)
        return datos_dia

    var = rng.uniform(0.85, 1.15, size=20)
    datos = {
        "altura": {
            "-M": simular(modelo_logistico, [45 * var[0], 0.05 * var[1], 40], 0.08),
            "+M": simular(modelo_logistico, [60 * var[2], 0.055 * var[3], 38], 0.08),
        },
        "biomasa": {
            "-M": simular(modelo_gompertz, [6.5 * var[4], 0.030 * var[5], 55], 0.12),
            "+M": simular(modelo_gompertz, [10.0 * var[6], 0.032 * var[7], 50], 0.12),
        },
        "diametro": {
            "-M": simular(modelo_logistico, [4.2 * var[8], 0.05 * var[9], 42], 0.07),
            "+M": simular(modelo_logistico, [5.8 * var[10], 0.055 * var[11], 38], 0.07),
        },
        "hojas": {
            "-M": simular(modelo_logistico, [14 * var[12], 0.045 * var[13], 45], 0.10),
            "+M": simular(modelo_logistico, [19 * var[14], 0.050 * var[15], 40], 0.10),
        },
        "area_foliar": {
            "-M": simular(modelo_logistico, [160 * var[16], 0.045 * var[17], 55], 0.10),
            "+M": simular(modelo_logistico, [700 * var[18], 0.050 * var[19], 50], 0.10),
        },
    }
    for grupo in datos["hojas"]:
        for dia in datos["hojas"][grupo]:
            datos["hojas"][grupo][dia] = np.clip(np.round(datos["hojas"][grupo][dia]), 1, None)
    return datos


def dias_disponibles(datos_var_grupo: dict) -> list:
    return sorted(datos_var_grupo.keys())


def flatten_replicas(datos_var_grupo: dict):
    """De {dia: [valores...]} a arrays planos (t, y) para curve_fit."""
    t_flat, y_flat = [], []
    for dia in sorted(datos_var_grupo.keys()):
        for v in datos_var_grupo[dia]:
            t_flat.append(dia)
            y_flat.append(v)
    return np.array(t_flat, dtype=float), np.array(y_flat, dtype=float)


def media_sd_por_dia(datos_var_grupo: dict):
    dias = dias_disponibles(datos_var_grupo)
    medias = np.array([np.mean(datos_var_grupo[d]) for d in dias])
    sds = np.array([np.std(datos_var_grupo[d], ddof=1) if len(datos_var_grupo[d]) > 1 else 0.0 for d in dias])
    ns = np.array([len(datos_var_grupo[d]) for d in dias])
    return np.array(dias, dtype=float), medias, sds, ns


def datos_a_formato_largo(datos: dict) -> pd.DataFrame:
    filas = []
    for variable, grupos in datos.items():
        for grupo, datos_dia in grupos.items():
            for dia, valores in datos_dia.items():
                for i, v in enumerate(valores, start=1):
                    filas.append({"variable": variable, "grupo": grupo, "dat": int(dia),
                                  "replica": i, "valor": round(float(v), 4)})
    return pd.DataFrame(filas)


def _df_a_datos(df: pd.DataFrame) -> dict:
    datos = {}
    for (variable, grupo, dia), grupo_df in df.groupby(["variable", "grupo", "dat"]):
        datos.setdefault(variable, {}).setdefault(grupo, {})[int(dia)] = grupo_df["valor"].to_numpy(dtype=float)
    return datos


def largo_a_datos(filas: list) -> dict:
    """Inverso de datos_a_formato_largo: de una lista de registros
    {variable, grupo, dat, replica, valor} a DATOS[variable][grupo][dia] = array.
    `filas` puede ser una lista de dicts o de modelos Pydantic con esos campos."""
    registros = [f.model_dump() if hasattr(f, "model_dump") else dict(f) for f in filas]
    df = pd.DataFrame(registros)
    return _df_a_datos(df)


def generar_plantilla_excel() -> bytes:
    df = datos_a_formato_largo(generar_datos(42))
    buffer = io.BytesIO()
    with pd.ExcelWriter(buffer, engine="openpyxl") as writer:
        df.to_excel(writer, sheet_name="datos", index=False)
        instrucciones = pd.DataFrame({
            "Instrucciones": [
                "Columna 'variable': altura, biomasa, diametro, hojas o area_foliar (en minúsculas, tal cual).",
                "Columna 'grupo': -M (sin inocular) o +M (inoculado).",
                "Columna 'dat': día después del trasplante (número entero).",
                "Columna 'replica': número de repetición/planta para ese día y grupo (1, 2, 3...).",
                "Columna 'valor': la medición.",
                "No hace falta el mismo número de réplicas en todos los días, pero se recomienda.",
                "Esta hoja trae datos de EJEMPLO (simulados) solo para mostrar el formato esperado.",
            ]
        })
        instrucciones.to_excel(writer, sheet_name="instrucciones", index=False)
    return buffer.getvalue()


def cargar_datos_desde_archivo(contenido: bytes, nombre_archivo: str):
    """Lee un CSV/Excel en formato largo (bytes) y lo convierte a la estructura
    DATOS[variable][grupo][dia] = array. Devuelve (datos, error)."""
    buf = io.BytesIO(contenido)
    try:
        if nombre_archivo.lower().endswith(".csv"):
            df = pd.read_csv(buf)
        else:
            df = pd.read_excel(buf, sheet_name=0)
    except Exception as e:
        return None, f"No se pudo leer el archivo: {e}"

    df.columns = [c.strip().lower() for c in df.columns]
    columnas_esperadas = {"variable", "grupo", "dat", "valor"}
    faltantes = columnas_esperadas - set(df.columns)
    if faltantes:
        return None, f"Faltan columnas obligatorias: {', '.join(sorted(faltantes))}. Usa la plantilla."

    df["variable"] = df["variable"].astype(str).str.strip().str.lower()
    df["grupo"] = df["grupo"].astype(str).str.strip()
    if not set(df["variable"].unique()).issubset(VARIABLES_VALIDAS):
        return None, f"La columna 'variable' solo admite: {VARIABLES_VALIDAS}. Encontrado: {set(df['variable'].unique())}"
    if not set(df["grupo"].unique()).issubset(GRUPOS_VALIDOS):
        return None, f"La columna 'grupo' solo admite: {GRUPOS_VALIDOS}. Encontrado: {set(df['grupo'].unique())}"

    try:
        df["dat"] = df["dat"].astype(int)
        df["valor"] = df["valor"].astype(float)
    except Exception:
        return None, "Las columnas 'dat' y 'valor' deben ser numéricas."

    if "replica" not in df.columns:
        df["replica"] = df.groupby(["variable", "grupo", "dat"]).cumcount() + 1

    variables_presentes = sorted(df["variable"].unique())
    datos = {v: {"-M": {}, "+M": {}} for v in variables_presentes}
    for (variable, grupo, dia), grupo_df in df.groupby(["variable", "grupo", "dat"]):
        datos[variable][grupo][int(dia)] = grupo_df["valor"].to_numpy()

    for variable in list(datos.keys()):
        for grupo in list(datos[variable].keys()):
            if len(datos[variable][grupo]) == 0:
                return None, f"No hay datos para variable='{variable}', grupo='{grupo}'."

    return datos, None


def advertir_dias_insuficientes(datos: dict) -> list:
    """Calcula (sin mostrar) los avisos de dias de muestreo insuficientes por
    variable/grupo/modelo. Devuelve una lista de dicts para que la UI los renderice."""
    avisos = []
    for variable in datos:
        for grupo in datos[variable]:
            n_dias = len(datos[variable][grupo])
            modelos_insuf = [
                {"modelo": m, "dias_requeridos": len(info["nombres_param"])}
                for m, info in MODELOS.items() if n_dias < len(info["nombres_param"])
            ]
            if modelos_insuf:
                avisos.append({
                    "variable": variable, "grupo": grupo, "dias_disponibles": n_dias,
                    "modelos_insuficientes": modelos_insuf,
                })
    return avisos
