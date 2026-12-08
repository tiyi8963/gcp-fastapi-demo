import os
from fastapi import FastAPI

app = FastAPI(title="GCP CI/CD FastAPI Demo")


@app.get("/")
def root():
    return {
        "message": "Hello from GCP Auto Deploy v1!",
        "branch": os.getenv("APP_BRANCH", "main"),
    }


@app.get("/health")
def health():
    return {"status": "ok"}
