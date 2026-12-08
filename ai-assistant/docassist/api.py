"""HTTP API:  uvicorn docassist.api:app  ->  POST /ask {"question": "..."}"""
import os

from fastapi import FastAPI
from pydantic import BaseModel

from .assistant import DocAssistant
from .retriever import BM25Index

app = FastAPI(title="DocAssist API")
_bot: DocAssistant | None = None


def bot() -> DocAssistant:
    global _bot
    if _bot is None:
        _bot = DocAssistant(BM25Index.from_dir(os.getenv("DOCASSIST_DOCS", "sample_docs")))
    return _bot


class Ask(BaseModel):
    question: str


@app.post("/ask")
def ask(body: Ask):
    a = bot().ask(body.question)
    return {"answer": a.text, "sources": a.sources, "refused": a.refused}


@app.get("/health")
def health():
    return {"status": "ok"}
