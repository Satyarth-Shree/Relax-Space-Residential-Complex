from mysql.connector.pooling import MySQLConnectionPool
from pwdlib import PasswordHash
from pydantic import BaseModel, Field, EmailStr
import time
import secrets

status_pooling = MySQLConnectionPool(
    pool_name = "status_pool",
    pool_size = 5,
    host = "localhost",
    user = "YOUR_USER_NAME",
    password = "YOUR_USER_PASSWORD",
    database = "YOUR_DATABASE_NAME"
)

class Credentials(BaseModel):
    gmail: EmailStr
    password: str = Field(min_length = 8, max_length = 40)

def password_verification(password: str, email: str, hashed_password: str):
    password_hash = PasswordHash.recommended()
    isCorrect = password_hash.verify(password, hashed_password)
    return isCorrect

def fetch_applicant_details(gmail: str):
    connection = status_pooling.get_connection()
    cursor = connection.cursor()

    query = "select * from APPLICANTS where Gmail = %s"
    values = (gmail,)

    cursor.execute(query, values)
    result = cursor.fetchall()

    cursor.close()
    connection.close()

    return {
        "Name": result[0][0],
        "Gmail": result[0][1],
        "Year of birth": result[0][2],
        "Month of birth": result[0][3],
        "Day of birth": result[0][4],
        "Aadhar Number": result[0][5],
        "Contact Number": result[0][6],
        "Address": result[0][7],
        "Status": result[0][10],
        "Room seater": result[0][11]
        
    }

def verify_applicant_details(credentials: Credentials):
    connection = status_pooling.get_connection()
    cursor = connection.cursor()
    
    query = """
        select password_hash from APPLICANTS where Gmail = %s
    """
    values = (credentials.gmail,)

    cursor.execute(query, values)
    result = cursor.fetchall()

    if len(result) == 0:
        return False

    isVerified = password_verification (
        credentials.password,
        credentials.gmail,
        result[0][0]
    )

    cursor.close()
    connection.close()

    if not isVerified:
        return False
    return True

    

    
    
