from fastapi import FastAPI, Request, HTTPException
from fastapi.responses import RedirectResponse
from fastapi.middleware.cors import CORSMiddleware 
from pwdlib import PasswordHash
from residents_application import NewResidents
from view_application_status import Credentials
import view_application_status
import residents_application 
import time
import secrets

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins = ["http://127.0.0.1:8001", "http://localhost:8001", "https://relaxspace.satyarthshree.com"],
    allow_credentials = True,
    allow_methods = ["*"],
    allow_headers = ["*"]
)

sessions = {}


@app.post("/resident-application")
def resident_application(application: NewResidents):
    result = residents_application.create_application(application)
    token = secrets.token_urlsafe(32)
    sessions[token] = time.time() + 120
    response = RedirectResponse(url = "/dashboard/applicant", status_code = 303)
    response.set_cookie(
        "application_status_cookie",
        token,
        httponly= True
    )
    response.set_cookie(
        "gmail",
        application.gmail,
        httponly = True
    )
    return response


@app.post("/application-status")
def view_application(credentials: Credentials):
    result = view_application_status.verify_applicant_details(credentials)

    if result == False:
        return {
            "message": "Email ID or password is wrong!"
        }
    
    token = secrets.token_urlsafe(32)
    sessions[token] = time.time() + 120
    response = RedirectResponse(url = "/dashboard/applicant", status_code = 303)
    response.set_cookie(
        "application_status_cookie",
        token,
        httponly=True
    )
    response.set_cookie(
        "gmail",
        credentials.gmail,
        httponly = True
    )
    return response

@app.get("/dashboard/applicant")
def applicant_dashboard(request: Request):
    token = request.cookies.get("application_status_cookie")

    if token not in sessions or sessions[token] < time.time():
        raise HTTPException(
            status_code = 401,
            detail = "Unauthorized entry or session expired!!"
        )

    gmail = request.cookies.get("gmail")
    details = view_application_status.fetch_applicant_details(str(gmail))
    return details 

@app.get("/backend/room-seator")
def room_seator():
    return {
        "room_choices": [
            "1 SEATER",
            "2 SEATER",
            "3 SEATER",
            "4 SEATER",
            "5 SEATER",
            "6 SEATER",
            "7 SEATER",
            "8 SEATER"
        ]
    }

