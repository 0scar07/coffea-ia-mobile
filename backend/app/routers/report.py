# -*- coding: utf-8 -*-
from fastapi import APIRouter
from fastapi.responses import Response

from ..models.data import largo_a_datos
from ..models.report import generar_reporte_pdf
from ..converters import lista_plana_a_resultados_anidados
from ..schemas import ReportRequest

router = APIRouter(tags=["report"])


@router.post("/report/pdf")
def reporte_pdf(body: ReportRequest):
    datos = largo_a_datos(body.datos)
    resultados = lista_plana_a_resultados_anidados(body.resultados)
    pdf_bytes = generar_reporte_pdf(
        datos=datos, resultados=resultados, variables=body.variables, modelos=body.modelos,
        fuente_datos=body.fuente, etiqueta_lote=body.etiqueta_lote, cita=body.cita,
    )
    return Response(
        content=pdf_bytes, media_type="application/pdf",
        headers={"Content-Disposition": "attachment; filename=reporte_coffea_modelos.pdf"},
    )
