import os

class Settings:
    PROJECT_NAME: str = "MELO"
    VERSION: str = "0.1.0"
    API_V1_STR: str = "/api/v1"
    
    # SQLite Database Configuration
    DATABASE_FILE: str = "melo.db"
    DATABASE_URL: str = os.getenv("DATABASE_URL", f"sqlite:///{DATABASE_FILE}")

settings = Settings()
