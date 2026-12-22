from typing import List, Optional
import pyodbc
import bcrypt
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel

CONN_STR = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost\\SQLEXPRESS;"
    "DATABASE=univ_db;"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)

app = FastAPI(title="University API")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

def get_conn():
    return pyodbc.connect(CONN_STR)

def fetch_all(sql: str, params: tuple = ()):
    with get_conn() as conn:
        cursor = conn.cursor()
        cursor.execute(sql, params)
        cols = [c[0] for c in cursor.description]
        return [dict(zip(cols, row)) for row in cursor.fetchall()]

def fetch_one(sql: str, params: tuple = ()):
    rows = fetch_all(sql, params)
    return rows[0] if rows else None

def execute(sql: str, params: tuple = ()):
    try:
        with get_conn() as conn:
            cursor = conn.cursor()
            cursor.execute(sql, params)
            result = cursor.fetchone() if cursor.description else None
            conn.commit()
            return result[0] if result else None
    except pyodbc.Error as e:
        raise HTTPException(status_code=400, detail=str(e.args[1] if len(e.args) > 1 else e))

class LoginRequest(BaseModel):
    email: str
    password: str

@app.post("/login")
def login(body: LoginRequest):
    user = fetch_one(
        "SELECT user_id, full_name, email, role, password_hash FROM users WHERE email = ?",
        (body.email,),
    )
    
    if not user or not bcrypt.checkpw(body.password.encode('utf-8'), user["password_hash"].encode('utf-8')):
        raise HTTPException(status_code=401, detail="Wrong email or password")
    
    user.pop("password_hash")
    return user

@app.get("/students")
def get_students():
    return fetch_all("SELECT * FROM students")

@app.get("/professors")
def get_professors():
    return fetch_all("SELECT * FROM professors")
