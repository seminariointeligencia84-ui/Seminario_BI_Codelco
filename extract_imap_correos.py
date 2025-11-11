#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
Extract IMAP -> CSV normalizados (Solicitud y Validación)
- Clasifica en SOLICITUD / VALIDACION
- Extrae con regex los campos clave
- Normaliza:
    * sv_id  -> SV-00000
    * fechas -> YYYY-MM-DD
    * resultado -> Aprobada / Rechazada / Pendiente
- Escribe:
    * correos_solicitud.csv
    * correos_validacion.csv

Uso:
  python extract_imap_correos.py --mailbox "[Gmail]/Todos" --outdir "./"
"""

import imaplib, email, re, argparse, logging, sys
from email.header import decode_header, make_header
from email.utils import parsedate_to_datetime
from datetime import datetime, timedelta
from pathlib import Path
import pandas as pd

# =========== CONFIG IMAP (completa tus credenciales) ===========
IMAP_HOST   = "imap.gmail.com"
IMAP_USER   = "seminariointeligencia84@gmail.com"        # <--- tu correo
IMAP_PASS   = "jiiuuceqzsaezxni"    # <--- tu App Password si usas 2FA
TZ_OFFSET_HOURS = -3       # America/Santiago

# =========== Palabras clave para clasificar ===========
KEYS_SOLICITUD = [
    "[SOLICITUD]", "Solicitud de Vacante", "Solicitud Vacante", "Nueva Solicitud",
    "Requisición de Personal", "Requisicion de Personal", "Requisición", "Requisicion",
    "Apertura de Vacante", "Solicitud Puesto", "Req:", "REQ ", "SV-"
]
KEYS_VALIDACION = [
    "Resultado de Validación", "Resultado de Validacion",
    "Validación de Solicitud", "Validacion de Solicitud",
    "Validación CO", "Validacion CO",
    "Carta de Oferta", "CO-"
]

# =========== Columnas destino ===========
SOL_COLUMNS = [
    "sv_id","date_utc","date_local","from_email","to_emails","subject",
    "fecha_solicitud","gerencia","puesto_solicitado","contrato_tipo",
    "solicitante","motivo","estado_inicial"
]
VAL_COLUMNS = [
    "sv_id","date_utc","date_local","from_email","to_emails","subject",
    "fecha_aprobacion","resultado","comentarios","remitente"
]

# =========== Regex de parseo ===========
RGX_SV_ID_SOL    = re.compile(r"ID\s+Solicitud[:=]\s*(SV-\d+)", re.I)
RGX_FECHA_SOL    = re.compile(r"Fecha\s+Solicitud[:=]\s*([0-9/\-\.]+)", re.I)
RGX_GERENCIA     = re.compile(r"Gerencia(?:/Subgerencia|/Unidad)?:\s*(.+)", re.I)
RGX_PUESTO       = re.compile(r"Puesto\s+Solicitado[:=]\s*(.+)", re.I)
RGX_CONTRATO     = re.compile(r"Tipo\s+Contrato[:=]\s*(.+)", re.I)
RGX_SOLICITANTE  = re.compile(r"Solicitante[:=]\s*(.+?)(?:<|$)", re.I)
RGX_MOTIVO       = re.compile(r"Motivo[:=]\s*(.+)", re.I)
RGX_ESTADO_INI   = re.compile(r"Estado\s+inicial[:=]\s*(.+)", re.I)

RGX_SV_ID_VAL    = re.compile(r"ID\s*Solicitud[:=]\s*(SV-\d+)", re.I)
RGX_FECHA_APROB  = re.compile(r"Fecha\s*Aprobaci[oó]n/?Rechazo[:=]\s*([0-9/\-\.]+)", re.I)
RGX_RESULTADO    = re.compile(r"Resultado[:=]\s*(Aprobada|Rechazada|Pendiente)", re.I)
RGX_COMENTARIOS  = re.compile(r"Comentarios?[:=]\s*(.+)", re.I)
RGX_REMITENTE    = re.compile(r"Remitente[:=]\s*(.+)", re.I)

# =========== Helpers ===========
def _decode(h):
    if h is None: return ""
    try:
        return str(make_header(decode_header(h)))
    except Exception:
        return str(h)

def _get_body(msg):
    if msg.is_multipart():
        for part in msg.walk():
            ctype = part.get_content_type()
            disp = str(part.get("Content-Disposition") or "")
            if ctype == "text/plain" and "attachment" not in (disp or "").lower():
                try:
                    return part.get_payload(decode=True).decode(part.get_content_charset() or "utf-8", errors="replace")
                except Exception:
                    pass
        # fallback
        for part in msg.walk():
            if part.get_content_type() in ("text/plain","text/html"):
                try:
                    return part.get_payload(decode=True).decode(part.get_content_charset() or "utf-8", errors="replace")
                except Exception:
                    pass
        return ""
    else:
        try:
            return msg.get_payload(decode=True).decode(msg.get_content_charset() or "utf-8", errors="replace")
        except Exception:
            return ""

def _list_addrs(hdr):
    import email.utils
    addrs = email.utils.getaddresses([hdr or ""])
    return "; ".join([a for _,a in addrs])

def _classify(subject, body):
    subj = (subject or "").lower()
    bodyl = (body or "").lower()
    if any(k.lower() in subj or k.lower() in bodyl for k in KEYS_VALIDACION):
        return "VALIDACION"
    if any(k.lower() in subj or k.lower() in bodyl for k in KEYS_SOLICITUD):
        return "SOLICITUD"
    # Heurísticas de respaldo
    if RGX_SV_ID_VAL.search(bodyl) and RGX_RESULTADO.search(bodyl):
        return "VALIDACION"
    if RGX_SV_ID_SOL.search(bodyl) and RGX_PUESTO.search(bodyl):
        return "SOLICITUD"
    return "DESCONOCIDO"

def norm_sv(s):
    s = (s or "").strip().upper()
    m = re.match(r"(SV[-\s]?)(\d+)", s)
    if m:
        return f"SV-{m.group(2).zfill(5)}"
    if s.isdigit():
        return f"SV-{s.zfill(5)}"
    return s

def norm_date(s):
    s = (s or "").strip()
    if not s: return ""
    # formatos comunes
    for fmt in ("%Y-%m-%d", "%d-%m-%Y", "%d/%m/%Y", "%Y/%m/%d", "%d.%m.%Y", "%Y.%m.%d"):
        try:
            return datetime.strptime(s, fmt).strftime("%Y-%m-%d")
        except Exception:
            pass
    # último intento con pandas
    try:
        return pd.to_datetime(s, errors="coerce").strftime("%Y-%m-%d")
    except Exception:
        return ""

def parse_solicitud(text):
    return {
        "sv_id":            (RGX_SV_ID_SOL.search(text) or [None,""])[1],
        "fecha_solicitud":  (RGX_FECHA_SOL.search(text) or [None,""])[1],
        "gerencia":         (RGX_GERENCIA.search(text) or [None,""])[1].strip(),
        "puesto_solicitado":(RGX_PUESTO.search(text) or [None,""])[1].strip(),
        "contrato_tipo":    (RGX_CONTRATO.search(text) or [None,""])[1].strip(),
        "solicitante":      (RGX_SOLICITANTE.search(text) or [None,""])[1].strip(),
        "motivo":           (RGX_MOTIVO.search(text) or [None,""])[1].strip(),
        "estado_inicial":   (RGX_ESTADO_INI.search(text) or [None,""])[1].strip(),
    }

def parse_validacion(text):
    return {
        "sv_id":            (RGX_SV_ID_VAL.search(text) or [None,""])[1],
        "fecha_aprobacion": (RGX_FECHA_APROB.search(text) or [None,""])[1],
        "resultado":        (RGX_RESULTADO.search(text) or [None,""])[1],
        "comentarios":      (RGX_COMENTARIOS.search(text) or [None,""])[1].strip(),
        "remitente":        (RGX_REMITENTE.search(text) or [None,""])[1].strip(),
    }

# =========== Main ===========
def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--mailbox", default="[Gmail]/Todos", help="Mailbox IMAP (p.ej. INBOX o [Gmail]/Todos)")
    parser.add_argument("--outdir", default=".", help="Directorio de salida para los CSV")
    args = parser.parse_args()

    logging.basicConfig(level=logging.INFO, format="%(levelname)s - %(message)s")
    outdir = Path(args.outdir); outdir.mkdir(parents=True, exist_ok=True)

    # 1) Conectar IMAP
    logging.info(f"Conectando a IMAP {IMAP_HOST} como {IMAP_USER}")
    M = imaplib.IMAP4_SSL(IMAP_HOST)
    M.login(IMAP_USER, IMAP_PASS)
    typ, _ = M.select(args.mailbox)
    if typ != "OK":
        logging.error("No se pudo abrir el mailbox")
        return 1

    status, data = M.search(None, "ALL")
    if status != "OK":
        logging.error("No se pudo listar correos")
        return 1

    ids = data[0].split()
    logging.info(f"Encontrados {len(ids)} mensajes en {args.mailbox}")

    sol_rows, val_rows = [], []

    # 2) Recorrer correos
    for num in ids:
        typ, msg_data = M.fetch(num, "(RFC822)")
        if typ != "OK" or not msg_data:
            continue

        raw_msg = None
        for part in msg_data:
            if isinstance(part, tuple):
                raw_msg = part[1]
        if raw_msg is None:
            continue

        msg = email.message_from_bytes(raw_msg)
        subject = _decode(msg.get("Subject"))
        from_email = _list_addrs(msg.get("From"))
        to_emails  = _list_addrs(msg.get("To"))

        # fechas
        dt_utc = None
        try:
            dt = parsedate_to_datetime(msg.get("Date"))
            if dt.tzinfo:
                dt_utc = dt.astimezone(datetime.utc).replace(tzinfo=None)
            else:
                dt_utc = dt
        except Exception:
            dt_utc = None
        date_utc   = dt_utc.isoformat(timespec="seconds") if dt_utc else ""
        date_local = (dt_utc + timedelta(hours=TZ_OFFSET_HOURS)).isoformat(timespec="seconds") if dt_utc else ""

        body = _get_body(msg)
        tipo = _classify(subject, body)

        if tipo == "SOLICITUD":
            p = parse_solicitud(body)
            sol_rows.append({
                "sv_id": p["sv_id"], "date_utc": date_utc, "date_local": date_local,
                "from_email": from_email, "to_emails": to_emails, "subject": subject,
                "fecha_solicitud": p["fecha_solicitud"], "gerencia": p["gerencia"],
                "puesto_solicitado": p["puesto_solicitado"], "contrato_tipo": p["contrato_tipo"],
                "solicitante": p["solicitante"], "motivo": p["motivo"], "estado_inicial": p["estado_inicial"]
            })

        elif tipo == "VALIDACION":
            p = parse_validacion(body)
            val_rows.append({
                "sv_id": p["sv_id"], "date_utc": date_utc, "date_local": date_local,
                "from_email": from_email, "to_emails": to_emails, "subject": subject,
                "fecha_aprobacion": p["fecha_aprobacion"], "resultado": p["resultado"],
                "comentarios": p["comentarios"], "remitente": p["remitente"]
            })

        else:
            # ignorar no-clasificados
            pass

    M.close(); M.logout()

    # 3) Normalizar y escribir CSV
    if sol_rows:
        df_sol = pd.DataFrame(sol_rows)
        df_sol["sv_id"] = df_sol["sv_id"].map(norm_sv)
        if "fecha_solicitud" in df_sol:
            df_sol["fecha_solicitud"] = df_sol["fecha_solicitud"].map(norm_date)
        df_sol.fillna("", inplace=True)
        out_sol = outdir / "correos_solicitud.csv"
        df_sol.to_csv(out_sol, index=False, encoding="utf-8")
        logging.info(f"OK -> {out_sol} ({df_sol.shape[0]} filas)")
    else:
        logging.warning("No se extrajeron SOLICITUDES.")
        pd.DataFrame(columns=SOL_COLUMNS).to_csv(outdir / "correos_solicitud.csv", index=False, encoding="utf-8")

    if val_rows:
        df_val = pd.DataFrame(val_rows)
        df_val["sv_id"] = df_val["sv_id"].map(norm_sv)
        if "fecha_aprobacion" in df_val:
            df_val["fecha_aprobacion"] = df_val["fecha_aprobacion"].map(norm_date)
        if "resultado" in df_val:
            mapping = {
                "aprobada":"Aprobada","rechazada":"Rechazada","pendiente":"Pendiente",
                "APROBADA":"Aprobada","RECHAZADA":"Rechazada","PENDIENTE":"Pendiente"
            }
            df_val["resultado"] = df_val["resultado"].astype(str).map(lambda x: mapping.get(x, x))
        df_val.fillna("", inplace=True)
        out_val = outdir / "correos_validacion.csv"
        df_val.to_csv(out_val, index=False, encoding="utf-8")
        logging.info(f"OK -> {out_val} ({df_val.shape[0]} filas)")
    else:
        logging.warning("No se extrajeron VALIDACIONES.")
        pd.DataFrame(columns=VAL_COLUMNS).to_csv(outdir / "correos_validacion.csv", index=False, encoding="utf-8")

    logging.info("FINALIZADO.")
    return 0

if __name__ == "__main__":
    sys.exit(main())
