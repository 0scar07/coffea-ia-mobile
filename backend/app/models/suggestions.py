# -*- coding: utf-8 -*-
"""Sugerencias de mejora. Portado de proyecto_coffea_hma/app/app.py (generar_sugerencias)."""


def generar_sugerencias(fuente_datos: str) -> list:
    universales = [
        "Validación cruzada (ajustar con una parte de los datos, comprobar con el resto).",
        "Documentar todos los supuestos explícitamente en la metodología.",
    ]
    if fuente_datos == "real":
        especificas = [
            "Validación externa con un segundo estudio publicado, idealmente con series de tiempo más largas.",
            "Ampliar el número de días de muestreo si el estudio de campo continúa, para cubrir también la "
            "fase de desaceleración del crecimiento (necesaria para que Logístico y Gompertz converjan de forma estable).",
            "Las réplicas individuales cargadas son sintéticas (generadas para reproducir la media y desviación "
            "estándar reportadas en el paper, no mediciones planta por planta) — tenerlo en cuenta al interpretar "
            "los intervalos de confianza.",
        ]
    else:
        especificas = [
            "Reemplazar los datos simulados por mediciones reales (sección *Datos de prueba*).",
        ]
    return especificas + universales
