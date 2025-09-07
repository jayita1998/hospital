from fastapi import FastAPI, UploadFile, File, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import List, Optional
from sqlalchemy import create_engine, Column, Integer, String, Boolean
from sqlalchemy.orm import sessionmaker, declarative_base
import os, re, shutil
import pytesseract
import cv2

DB_URL = "sqlite:///./data.db"
engine = create_engine(DB_URL, connect_args={"check_same_thread": False})
SessionLocal = sessionmaker(bind=engine, future=True)
Base = declarative_base()

class Hospital(Base):
    __tablename__ = "hospitals"
    id = Column(Integer, primary_key=True)
    name = Column(String, unique=True, nullable=False)

class ICDCode(Base):
    __tablename__ = "icd_codes"
    id = Column(Integer, primary_key=True)
    code = Column(String, unique=True, nullable=False)
    description = Column(String, nullable=False)

class Patient(Base):
    __tablename__ = "patients"
    id = Column(Integer, primary_key=True)
    hospital_id = Column(Integer, nullable=False)
    name = Column(String)
    sex = Column(String)
    dob = Column(String)
    m_number = Column(String, nullable=False)   # required
    a_number = Column(String, nullable=False)   # required
    admission_date = Column(String)
    icd_code = Column(String)
    discharged = Column(Boolean, default=False)

Base.metadata.create_all(engine)

def seed_if_empty():
    with SessionLocal() as db:
        if db.query(Hospital).count() == 0:
            db.add_all([
                Hospital(name="General Hospital"),
                Hospital(name="City Care Medical Center"),
                Hospital(name="Sunrise Health Clinic"),
                Hospital(name="St. Mary’s Hospital"),
            ])
        if db.query(ICDCode).count() == 0:
            db.add_all([
                ICDCode(code="A00", description="Cholera"),
                ICDCode(code="B00", description="Herpesviral infections"),
                ICDCode(code="C00", description="Malignant neoplasm of lip"),
                ICDCode(code="E11", description="Type 2 diabetes mellitus"),
                ICDCode(code="I10", description="Essential (primary) hypertension"),
            ])
        db.commit()

app = FastAPI(title="Hospital OCR Backend")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

@app.on_event("startup")
def on_startup():
    seed_if_empty()

@app.get("/")
def root():
    return {"status":"ok"}

# ----- Schemas -----
class HospitalOut(BaseModel):
    id:int; name:str
    class Config: from_attributes=True

class ICDOut(BaseModel):
    id:int; code:str; description:str
    class Config: from_attributes=True

class PatientIn(BaseModel):
    hospital_id:int
    name: Optional[str]=None
    sex: Optional[str]=None
    dob: Optional[str]=None
    m_number: str
    a_number: str
    admission_date: Optional[str]=None
    icd_code: Optional[str]=None

class PatientOut(PatientIn):
    id:int
    discharged:bool
    class Config: from_attributes=True

# ----- Endpoints -----
@app.get("/hospitals/", response_model=List[HospitalOut])
def list_hospitals():
    with SessionLocal() as db:
        return db.query(Hospital).all()

@app.get("/icd/", response_model=List[ICDOut])
def icd_list():
    with SessionLocal() as db:
        return db.query(ICDCode).all()

def _preprocess(img):
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    _, global_thresh = cv2.threshold(gray, 127, 255, cv2.THRESH_BINARY_INV)
    adaptive = cv2.adaptiveThreshold(gray, 255, cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
                                     cv2.THRESH_BINARY_INV, 15, 10)
    return global_thresh, adaptive

def _txt(img):
    return pytesseract.image_to_string(img)

def _parse(text):
    name = None
    m = re.search(r'([A-Z][A-Z\s]+),', text)
    if m:
        name = m.group(1).title().strip()

    sex = None
    s = re.search(r'\b(GIRL|BOY|F|M)\b', text, re.IGNORECASE)
    if s:
        ss = s.group(1).upper()
        sex = 'Female' if ss in ('F','GIRL') else ('Male' if ss in ('M','BOY') else None)

    dob = None
    d = re.search(r'DOB\s*[:\-]?\s*(\d{2}/\d{2}/\d{4})', text, re.IGNORECASE)
    if d:
        dob = d.group(1)

    m_number = None
    mm = re.search(r'M#\s*(\d+)', text, re.IGNORECASE)
    if mm: m_number = mm.group(1)

    a_number = None
    aa = re.search(r'A#\s*(\d+)', text, re.IGNORECASE)
    if aa: a_number = aa.group(1)

    return {"name": name, "sex": sex, "dob": dob, "m_number": m_number, "a_number": a_number}

@app.post("/ocr/")
async def ocr(file: UploadFile = File(...)):
    tmp = f"tmp_{file.filename}"
    with open(tmp, "wb") as f:
        shutil.copyfileobj(file.file, f)
    try:
        img = cv2.imread(tmp)
        if img is None:
            raise HTTPException(400, "Invalid image")
        g, a = _preprocess(img)
        t = _txt(g) + " " + _txt(a)
        return _parse(t)
    finally:
        try: os.remove(tmp)
        except: pass

@app.post("/patients/", response_model=PatientOut, status_code=201)
def create_patient(p: PatientIn):
    with SessionLocal() as db:
        if not p.m_number or not p.a_number:
            raise HTTPException(400, "m_number and a_number are required")
        obj = Patient(**p.dict(), discharged=False)
        db.add(obj); db.commit(); db.refresh(obj)
        return obj

@app.get("/patients/active", response_model=List[PatientOut])
def patients_active():
    with SessionLocal() as db:
        return db.query(Patient).filter_by(discharged=False).all()

@app.get("/patients/discharged", response_model=List[PatientOut])
def patients_discharged():
    with SessionLocal() as db:
        return db.query(Patient).filter_by(discharged=True).all()

@app.put("/patients/{pid}/discharge")
def discharge(pid:int):
    with SessionLocal() as db:
        obj = db.get(Patient, pid)
        if not obj: raise HTTPException(404, "Not found")
        obj.discharged = True
        db.commit()
        return {"ok": True}
