from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # LLM
    llm_api_key: str = ""
    llm_base_url: str = "https://api.openai.com/v1"
    llm_model: str = "gpt-4o"

    # Server
    host: str = "0.0.0.0"
    port: int = 8000

    # Database
    database_url: str = "sqlite+aiosqlite:///./xm_data.db"

    # Scheduler
    report_interval_minutes: int = 30

    # Security
    secret_key: str = "change-this-to-a-random-secret-key"

    model_config = {"env_file": ".env", "env_file_encoding": "utf-8"}


settings = Settings()
