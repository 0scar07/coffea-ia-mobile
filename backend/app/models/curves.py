# -*- coding: utf-8 -*-
"""Modelos matematicos de crecimiento. Portado literal de proyecto_coffea_hma/app/app.py (seccion 1)."""
import numpy as np

UNIDADES = {"altura": "cm", "biomasa": "g", "diametro": "mm", "hojas": "unidades", "area_foliar": "cm²"}
NOMBRE_VARIABLE = {
    "altura": "Altura", "biomasa": "Biomasa total (TDM)",
    "diametro": "Diámetro del tallo", "hojas": "Número de hojas",
    "area_foliar": "Área foliar",
}
N_REPLICAS = 5
VARIABLES_VALIDAS = {"altura", "biomasa", "diametro", "hojas", "area_foliar"}
GRUPOS_VALIDOS = {"-M", "+M"}


def modelo_exponencial(t, P0, r):
    return P0 * np.exp(r * t)


def modelo_logistico(t, K, k, Ti):
    return K / (1 + np.exp(-k * (t - Ti)))


def modelo_gompertz(t, K, k, Ti):
    return K * np.exp(-np.exp(-k * (t - Ti)))


MODELOS = {
    "Exponencial": {"func": modelo_exponencial, "nombres_param": ["P0", "r"]},
    "Logístico":   {"func": modelo_logistico,   "nombres_param": ["K", "k", "Ti"]},
    "Gompertz":    {"func": modelo_gompertz,    "nombres_param": ["K", "k", "Ti"]},
}

TEXTOS_MODELOS = {
    "Exponencial": {
        "num": "01", "ecuacion": r"P(t) = P_0 \cdot e^{r \cdot t}",
        "parametros": [("P0", "Valor inicial de la variable en t = 0 (altura o biomasa al trasplante)."),
                       ("r", "Tasa de crecimiento relativo (día⁻¹): qué tan rápido crece la planta en proporción a su tamaño actual.")],
        "supuesto": "Crecimiento a tasa constante proporcional al tamaño, sin límite superior. El modelo más simple de los tres.",
        "cuando_usar": "Como línea base de comparación y para describir la fase inicial (primeras semanas), antes de que aparezcan limitaciones de recursos, luz o espacio.",
        "limitacion": "No es realista a largo plazo: ninguna planta crece de forma indefinida. Suele ajustar peor en el rango completo de 0 a 120 días.",
    },
    "Logístico": {
        "num": "02", "ecuacion": r"P(t) = \dfrac{K}{1 + e^{-k (t - T_i)}}",
        "parametros": [("K", "Capacidad de carga: valor máximo asintótico que alcanza la planta."),
                       ("k", "Tasa de crecimiento: qué tan rápido se acerca la curva a K."),
                       ("Ti", "Punto de inflexión: momento donde el crecimiento pasa de acelerar a desacelerar.")],
        "supuesto": "Curva en forma de S simétrica: aceleración y desaceleración ocurren con la misma velocidad relativa alrededor de Ti.",
        "cuando_usar": "Modelo clásico de crecimiento poblacional/vegetal cuando se espera que la desaceleración sea simétrica a la aceleración inicial.",
        "limitacion": "La simetría puede no representar bien casos donde la planta tarda mucho más en frenar de lo que tardó en acelerar.",
    },
    "Gompertz": {
        "num": "03", "ecuacion": r"P(t) = K \cdot e^{-e^{-k (t - T_i)}}",
        "parametros": [("K", "Capacidad de carga: valor máximo asintótico."),
                       ("k", "Tasa de crecimiento."),
                       ("Ti", "Punto de inflexión de la curva.")],
        "supuesto": "Curva en S asimétrica: la desaceleración hacia K es más lenta y gradual que la aceleración inicial.",
        "cuando_usar": "Muy usado en fisiología vegetal: suele ajustar mejor cuando la fase de freno se prolonga más que la fase de arranque, algo común en vivero.",
        "limitacion": "Su asimetría implícita puede volverse menos estable que el logístico cuando el dataset tiene muy pocos puntos.",
    },
}

P0_INICIAL = {
    "Exponencial": lambda y: [max(y[0], 0.1), 0.02],
    "Logístico":   lambda y: [max(y) * 1.3, 0.05, 50],
    "Gompertz":    lambda y: [max(y) * 1.3, 0.03, 50],
}
