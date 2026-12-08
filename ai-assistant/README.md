# DocAssist — AI Document Q&A (RAG with Claude)

Ask questions about your own documents (FAQs, policies, manuals) and get **grounded answers with citations**. It retrieves the relevant passages first, then asks **Claude (Opus 5.5)** to answer *only* from them, so it doesn't make things up.

## How it works
1. **Index**: `.md` / `.txt` files are chunked by paragraph and indexed with a dependency-free **BM25** retriever.
2. **Retrieve**: finds the top-k chunks for the question.
3. **Generate**: Claude answers from those chunks and cites them as `[file.md#n]`. If the answer isn't there, it says so.
4. **Follow-ups**: conversation history is kept for multi-turn chat.

It also handles refusals (with server-side model fallback), rate limits, network errors and missing credentials. If nothing relevant is found, it skips the API call entirely, which saves cost.

## Run
```bash
pip install -r requirements.txt
ant auth login                         # or set ANTHROPIC_API_KEY (see .env.example)
python -m docassist.cli --docs sample_docs
python -m docassist.cli -q "How much can I send to a new payee?"
uvicorn docassist.api:app              # POST /ask {"question": "..."}
pytest                                 # 8 tests, Claude mocked, no API key needed
```

Example answer:
> A new payee can receive at most Rs 50,000 in the first 24 hours after being added [novabank_faq.md#0].

Point `--docs` at any folder to make a support bot for any business.
