from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    DATABASE_URL: str = "postgresql+psycopg2://skillscope_user:skillscope_password@postgres:5432/skillscope_db"
    SECRET_KEY: str = "change-me-before-the-defense"
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24  # 24 hours
    DEMO_ADMIN_PASSWORD: str = ""
    # On by default so `docker-compose up` always yields a demo-ready database.
    SEED_DEMO_DATA: bool = True

    class Config:
        env_file = ".env"


settings = Settings()
