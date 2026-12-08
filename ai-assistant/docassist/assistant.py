"""Answers questions with Claude, grounded only in retrieved chunks, with [source#n] citations."""
from __future__ import annotations

import os
from dataclasses import dataclass, field

import anthropic

from .retriever import BM25Index, Chunk

MODEL = os.getenv("DOCASSIST_MODEL", "claude-opus-5-5")

SYSTEM = (
    "You are DocAssist, a support assistant that answers strictly from the provided context.\n"
    "- Cite every factual sentence with the chunk reference in square brackets, e.g. [faq.md#2].\n"
    "- If the context does not contain the answer, say you don't know and suggest contacting support. "
    "Do not invent policies, numbers or dates.\n"
    "- Be concise: a short answer, then bullet points if steps are involved."
)


def build_context(hits: list[tuple[Chunk, float]]) -> str:
    return "\n\n".join(f'<chunk ref="{c.ref}">\n{c.text}\n</chunk>' for c, _ in hits)


@dataclass
class Answer:
    text: str
    sources: list[str]
    refused: bool = False
    usage: dict = field(default_factory=dict)


class DocAssistant:
    def __init__(self, index: BM25Index, client: anthropic.Anthropic | None = None, k: int = 4):
        self.index, self.k = index, k
        self.client = client or anthropic.Anthropic()  # uses `ant auth login` or ANTHROPIC_API_KEY
        self.history: list[dict] = []

    def ask(self, question: str) -> Answer:
        hits = self.index.search(question, self.k)
        if not hits:
            return Answer("I couldn't find anything about that in the documents. "
                          "Please contact support for help.", [])
        user_turn = {"role": "user",
                     "content": f"<context>\n{build_context(hits)}\n</context>\n\nQuestion: {question}"}
        response = self.client.beta.messages.create(
            model=MODEL,
            max_tokens=16000,
            system=SYSTEM,
            output_config={"effort": "medium"},
            betas=["server-side-fallback-2026-07-01"],
            fallbacks="default",
            messages=[*self.history, user_turn],
        )
        if response.stop_reason == "refusal":
            return Answer("Sorry, I can't help with that request.", [], refused=True)
        text = "".join(b.text for b in response.content if b.type == "text").strip()
        # keep the full content (incl. thinking blocks) for multi-turn follow-ups
        self.history += [user_turn, {"role": "assistant", "content": response.content}]
        cited = [c.ref for c, _ in hits if f"[{c.ref}]" in text]
        usage = {"input_tokens": response.usage.input_tokens, "output_tokens": response.usage.output_tokens}
        return Answer(text, cited, usage=usage)
