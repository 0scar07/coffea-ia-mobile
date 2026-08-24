# -*- coding: utf-8 -*-
"""Generacion del reporte PDF. Portado de proyecto_coffea_hma/app/app.py (seccion
"Exportar reporte"), sin dependencias de Streamlit: recibe los datos y resultados ya
calculados en vez de leerlos de st.session_state."""
import io
import tempfile
from datetime import datetime

import numpy as np
import plotly.graph_objects as go
from plotly.subplots import make_subplots
from fpdf import FPDF
from PIL import Image

from .curves import MODELOS, NOMBRE_VARIABLE, UNIDADES
from .data import media_sd_por_dia
from .suggestions import generar_sugerencias

PDF_INK = (32, 28, 24)
PDF_MUTED = (140, 133, 120)
PDF_ACCENT = (168, 67, 43)
PDF_HEADER_BG = (32, 28, 24)
PDF_ROW_ALT = (241, 236, 227)


def limpiar_texto(s: str) -> str:
    reemplazos = {
        "−": "-", "·": "-", "→": "->", "²": "2", "±": "+/-",
        "–": "-", "—": "-",
        "‘": "'", "’": "'", "“": '"', "”": '"',
    }
    for a, b in reemplazos.items():
        s = s.replace(a, b)
    return s.encode("latin-1", "replace").decode("latin-1")


class ReportePDF(FPDF):
    def __init__(self, etiqueta_lote: str, *args, **kwargs):
        super().__init__(*args, **kwargs)
        self._etiqueta_lote = etiqueta_lote

    def header(self):
        if self.page_no() == 1:
            return
        self.set_font("Helvetica", "", 8)
        self.set_text_color(*PDF_MUTED)
        self.cell(0, 8, limpiar_texto(f"Coffea IA - {self._etiqueta_lote}"), align="L")
        self.set_x(-40)
        self.cell(30, 8, datetime.now().strftime("%d/%m/%Y"), align="R", ln=1)
        self.set_draw_color(*PDF_MUTED)
        self.set_line_width(0.2)
        self.line(10, 16, 200, 16)
        self.ln(4)
        self.set_text_color(*PDF_INK)

    def footer(self):
        self.set_y(-15)
        self.set_font("Helvetica", "", 8)
        self.set_text_color(*PDF_MUTED)
        self.cell(0, 10, limpiar_texto(f"Coffea IA - Modelado de crecimiento | Pagina {self.page_no()}/{{nb}}"),
                  align="C")


def titulo_seccion(pdf, texto):
    if pdf.get_y() > 250:
        pdf.add_page()
    pdf.set_font("Helvetica", "B", 14)
    pdf.set_text_color(*PDF_INK)
    pdf.cell(0, 9, limpiar_texto(texto), ln=1)
    pdf.set_draw_color(*PDF_ACCENT)
    pdf.set_line_width(0.8)
    y = pdf.get_y()
    pdf.line(10, y, 55, y)
    pdf.set_line_width(0.2)
    pdf.ln(5)


def lista_con_vinetas(pdf, items, numerada=False):
    pdf.set_font("Helvetica", "", 10)
    pdf.set_text_color(*PDF_INK)
    for i, item in enumerate(items, start=1):
        marca = f"{i}." if numerada else "-"
        pdf.set_x(14)
        pdf.multi_cell(0, 5.8, limpiar_texto(f"{marca} {item}"))
        pdf.ln(0.5)
    pdf.ln(2)


def asegurar_espacio(pdf, alto_mm_necesario):
    if pdf.get_y() + alto_mm_necesario > pdf.page_break_trigger:
        pdf.add_page()


def insertar_imagen_png(pdf, png_bytes, ancho_mm=190):
    with tempfile.NamedTemporaryFile(suffix=".png", delete=False) as tmp_img:
        tmp_img.write(png_bytes)
        ruta_img = tmp_img.name
    with Image.open(ruta_img) as im:
        proporcion = im.height / im.width
    alto_mm = ancho_mm * proporcion
    asegurar_espacio(pdf, alto_mm + 6)
    pdf.image(ruta_img, w=ancho_mm)
    pdf.ln(5)


def _estado_texto(res: dict) -> str:
    if res["estado"] == "insuficiente":
        return f"Sin sufic. dias ({res['dias_disponibles']}/{res['dias_requeridos']})"
    if res["estado"] == "no_convergio":
        return "Sin ajuste"
    return "OK"


def generar_reporte_pdf(datos: dict, resultados: dict, variables: list, modelos: list,
                         fuente_datos: str, etiqueta_lote: str, cita: str = "") -> bytes:
    pdf = ReportePDF(etiqueta_lote)
    pdf.alias_nb_pages()
    pdf.set_auto_page_break(auto=True, margin=18)
    pdf.add_page()

    # --- Portada / encabezado ---
    pdf.set_font("Helvetica", "B", 20)
    pdf.set_text_color(*PDF_INK)
    pdf.cell(0, 12, limpiar_texto("Coffea arabica - Modelos de crecimiento"), ln=1)
    pdf.set_font("Helvetica", "", 10)
    pdf.set_text_color(*PDF_MUTED)
    fuente_txt = "Datos reales" if fuente_datos == "real" else etiqueta_lote
    pdf.cell(0, 6, limpiar_texto(f"{fuente_txt} | Generado el {datetime.now().strftime('%d/%m/%Y %H:%M')}"), ln=1)
    if fuente_datos == "real" and cita:
        pdf.set_font("Helvetica", "I", 9)
        pdf.multi_cell(0, 5, limpiar_texto(f"Fuente: {cita}"))
    pdf.set_text_color(*PDF_INK)
    pdf.set_draw_color(*PDF_ACCENT)
    pdf.set_line_width(1.0)
    pdf.line(10, pdf.get_y() + 2, 200, pdf.get_y() + 2)
    pdf.set_line_width(0.2)
    pdf.ln(10)

    # --- Metodologia ---
    titulo_seccion(pdf, "Metodologia")
    pdf.set_font("Helvetica", "", 10)
    texto_metodo = (
        "Se compararon tres modelos de crecimiento (Exponencial, Logistico, Gompertz) "
        "ajustados por minimos cuadrados no lineales (scipy.optimize.curve_fit) sobre "
        "las replicas de cada dia, para dos grupos: -M (sin inocular, control) y "
        "+M (inoculado con hongos micorrizicos arbusculares)."
    )
    pdf.multi_cell(0, 5.8, limpiar_texto(texto_metodo))
    pdf.ln(6)

    # --- Resultados por variable ---
    for variable in variables:
        asegurar_espacio(pdf, 40)
        titulo_seccion(pdf, f"Resultados - {NOMBRE_VARIABLE[variable]}")

        sin_curva = all(resultados[variable][g][m]["estado"] == "insuficiente"
                         for g in datos[variable] for m in modelos)

        if sin_curva:
            dias_g, medias_g, _, _ = media_sd_por_dia(datos[variable]["-M"])
            _, medias_p, _, _ = media_sd_por_dia(datos[variable]["+M"])
            dia_final = int(dias_g[-1])
            val_m, val_p = medias_g[-1], medias_p[-1]
            diff_pct = (val_p - val_m) / val_m * 100 if val_m != 0 else float("nan")
            pdf.set_font("Helvetica", "", 10)
            pdf.multi_cell(0, 5.8, limpiar_texto(
                f"Comparacion directa, dia {dia_final} (sin curva: dias insuficientes para ajustar un "
                f"modelo): -M = {val_m:.2f} {UNIDADES[variable]} | +M = {val_p:.2f} {UNIDADES[variable]} "
                f"| diferencia = {diff_pct:+.1f}%"
            ))
            pdf.ln(4)
            continue

        anchos = [18, 24, 46, 20, 20, 20]
        encabezados = ["Grupo", "Modelo", "Estado", "R2", "RMSE", "MAE"]
        pdf.set_font("Helvetica", "B", 9)
        pdf.set_fill_color(*PDF_HEADER_BG)
        pdf.set_text_color(255, 255, 255)
        for enc, w in zip(encabezados, anchos):
            pdf.cell(w, 7, enc, border=0, align="C", fill=True)
        pdf.ln()
        pdf.set_font("Helvetica", "", 9)
        pdf.set_text_color(*PDF_INK)
        fila_i = 0
        for grupo in datos[variable]:
            for nombre_modelo in modelos:
                res = resultados[variable][grupo][nombre_modelo]
                estado = _estado_texto(res)
                fila = [grupo, nombre_modelo, estado,
                        f"{res['r2']:.4f}" if res["r2"] is not None and not np.isnan(res["r2"]) else "-",
                        f"{res['rmse']:.4f}" if res["rmse"] is not None and not np.isnan(res["rmse"]) else "-",
                        f"{res['mae']:.4f}" if res["mae"] is not None and not np.isnan(res["mae"]) else "-"]
                pdf.set_fill_color(*(PDF_ROW_ALT if fila_i % 2 == 0 else (255, 255, 255)))
                for val, w in zip(fila, anchos):
                    pdf.cell(w, 6.5, limpiar_texto(str(val)), border=0, align="C", fill=True)
                pdf.ln()
                fila_i += 1
        pdf.ln(4)

        hay_algun_ajuste = any(
            resultados[variable][g][m]["params"] is not None
            for g in datos[variable] for m in modelos
        )
        if hay_algun_ajuste:
            dias_todos_pdf = sorted(set(datos[variable]["-M"].keys()) | set(datos[variable]["+M"].keys()))
            t_fino = np.linspace(dias_todos_pdf[0], dias_todos_pdf[-1], 200)
            fig = make_subplots(rows=1, cols=len(modelos), subplot_titles=modelos)
            for i, nombre_modelo in enumerate(modelos, start=1):
                func = MODELOS[nombre_modelo]["func"]
                for grupo in datos[variable]:
                    res = resultados[variable][grupo][nombre_modelo]
                    color = "#9C968C" if grupo == "-M" else "#9A3324"
                    dias_g, medias_g, sds_g, _ = media_sd_por_dia(datos[variable][grupo])
                    fig.add_trace(go.Scatter(x=dias_g, y=medias_g, mode="markers", name=grupo,
                                              marker=dict(color=color, size=6),
                                              showlegend=(i == 1)), row=1, col=i)
                    if res["params"] is not None:
                        fig.add_trace(go.Scatter(x=t_fino, y=func(t_fino, *res["params"]), mode="lines",
                                                  line=dict(color=color), showlegend=False), row=1, col=i)
            fig.update_layout(height=280, width=900, paper_bgcolor="white", plot_bgcolor="white",
                               margin=dict(l=30, r=10, t=30, b=30))
            insertar_imagen_png(pdf, fig.to_image(format="png", scale=2))
        else:
            pdf.set_font("Helvetica", "I", 9)
            pdf.set_text_color(*PDF_MUTED)
            pdf.multi_cell(0, 5.5, limpiar_texto(
                "No se dibuja grafica: ningun modelo pudo ajustarse para esta variable."
            ))
            pdf.set_text_color(*PDF_INK)
            pdf.ln(3)

    # --- Conclusiones ---
    pdf.add_page()
    titulo_seccion(pdf, "Conclusiones")
    conclusiones = [
        "Los tres modelos se ajustan razonablemente, pero conviene comparar R2 y RMSE por variable "
        "antes de elegir el definitivo, en vez de asumir que uno domina siempre.",
        "La eleccion final entre Logistico y Gompertz debe basarse en cual describe mejor el patron "
        "biologico observado, no solo en R2/RMSE.",
        "El grupo +M muestra consistentemente valores mas altos que -M, lo que apoyaria la hipotesis "
        "de que la inoculacion con HMA favorece el crecimiento.",
    ]
    lista_con_vinetas(pdf, conclusiones, numerada=True)

    titulo_seccion(pdf, "Sugerencias")
    lista_con_vinetas(pdf, generar_sugerencias(fuente_datos), numerada=False)

    return bytes(pdf.output())
