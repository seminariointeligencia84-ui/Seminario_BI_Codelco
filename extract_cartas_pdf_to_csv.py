#!/usr/bin/env python3
# -*- coding: utf-8 -*-
import os, re, sys
import pandas as pd
from PyPDF2 import PdfReader

RGX = {
    "sv_id": re.compile(r"ID\s+Solicitud:\s*(SV-\d+)", re.I),
    "fecha_emision": re.compile(r"Fecha\s+Emisi[oó]n:\s*([0-9]{4}-[0-9]{2}-[0-9]{2})", re.I),
    "fecha_respuesta": re.compile(r"Fecha\s+Respuesta:\s*([0-9]{4}-[0-9]{2}-[0-9]{2})", re.I),
    "resultado_candidato": re.compile(r"Resultado\s+Candidato:\s*(Aceptada|Rechazada)", re.I),
    "tipo_cargo": re.compile(r"Tipo\s+de\s+Cargo:\s*(Profesional|Técnico)", re.I),
}

def extract_text(pdf_path):
    reader = PdfReader(pdf_path)
    text = ""
    for page in reader.pages:
        text += page.extract_text() or ""
        text += "\n"
    return text

def parse_pdf(pdf_path):
    txt = extract_text(pdf_path)
    out = {}
    for k, rgx in RGX.items():
        m = rgx.search(txt)
        out[k] = m.group(1).strip() if m else ""
    return out

def main(pdf_dir="pdf", out_csv="cartas_oferta_extraidas.csv"):
    rows = []
    for name in sorted(os.listdir(pdf_dir)):
        if name.lower().endswith(".pdf") and name.startswith("CO-"):
            path = os.path.join(pdf_dir, name)
            rows.append(parse_pdf(path))
    df = pd.DataFrame(rows, columns=["sv_id","fecha_emision","fecha_respuesta","resultado_candidato","tipo_cargo"])
    df.to_csv(out_csv, index=False, encoding="utf-8")
    print(f"OK -> {out_csv} ({len(df)} filas)")

if __name__ == "__main__":
    d = sys.argv[1] if len(sys.argv) > 1 else "pdf"
    out = sys.argv[2] if len(sys.argv) > 2 else "cartas_oferta_extraidas.csv"
    main(d, out)
