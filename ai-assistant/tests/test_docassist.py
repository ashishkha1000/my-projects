from types import SimpleNamespace as NS

from docassist.assistant import DocAssistant
from docassist.retriever import BM25Index, chunk_text, tokenize


def index():
    return BM25Index.from_dir("sample_docs")


def test_tokenize_drops_stopwords():
    assert tokenize("What is the FD rate?") == ["fd", "rate"]


def test_chunking_respects_size():
    chunks = chunk_text("x.md", "\n\n".join(["word " * 50] * 10), max_chars=600)
    assert len(chunks) > 1 and all(len(c.text) <= 600 for c in chunks)


def test_search_ranks_relevant_doc_first():
    top, _ = index().search("fixed deposit senior citizens rate")[0]
    assert top.source == "fixed_deposits.md"


def test_search_no_match():
    assert index().search("zebra quantum") == []


class FakeClient:
    def __init__(self, text, stop="end_turn"):
        self.calls = []
        msg = NS(stop_reason=stop, content=[NS(type="text", text=text)],
                 usage=NS(input_tokens=100, output_tokens=20))
        self.beta = NS(messages=NS(create=lambda **kw: (self.calls.append(kw), msg)[1]))


def test_ask_grounds_and_cites():
    fake = FakeClient("Up to Rs 50,000 in the first 24 hours [novabank_faq.md#0].")
    a = DocAssistant(index(), client=fake).ask("How much can I send to a new payee?")
    assert a.sources == ["novabank_faq.md#0"]
    kw = fake.calls[0]
    assert kw["model"] == "claude-opus-5-5" and kw["fallbacks"] == "default"
    assert "<chunk ref=" in kw["messages"][-1]["content"]


def test_follow_up_keeps_history():
    fake = FakeClient("ok")
    bot = DocAssistant(index(), client=fake)
    bot.ask("minimum balance savings")
    bot.ask("and current accounts minimum balance?")
    assert len(fake.calls[1]["messages"]) == 3


def test_refusal_handled():
    a = DocAssistant(index(), client=FakeClient("", stop="refusal")).ask("card freeze")
    assert a.refused and a.sources == []


def test_no_hits_skips_api_call():
    fake = FakeClient("x")
    a = DocAssistant(index(), client=fake).ask("zebra quantum")
    assert fake.calls == [] and "couldn't find" in a.text
