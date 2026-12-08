"""Interactive CLI:  python -m docassist.cli --docs sample_docs"""
import argparse

import anthropic

from .assistant import DocAssistant
from .retriever import BM25Index


def main() -> None:
    ap = argparse.ArgumentParser(description="Ask questions about a folder of .md/.txt documents.")
    ap.add_argument("--docs", default="sample_docs")
    ap.add_argument("-q", "--question", help="ask one question and exit")
    args = ap.parse_args()
    index = BM25Index.from_dir(args.docs)
    print(f"Indexed {len(index.chunks)} chunks from {args.docs}")
    bot = DocAssistant(index)
    questions = [args.question] if args.question else iter(lambda: input("\nYou: ").strip(), "exit")
    for q in questions:
        if not q:
            continue
        try:
            ans = bot.ask(q)
        except anthropic.AuthenticationError:
            raise SystemExit("No credentials: run `ant auth login` or set ANTHROPIC_API_KEY.")
        except anthropic.RateLimitError:
            print("Rate limited, try again shortly."); continue
        except anthropic.APIConnectionError:
            print("Network error reaching the API."); continue
        print(f"\nDocAssist: {ans.text}")
        if ans.sources:
            print("Sources:", ", ".join(ans.sources))


if __name__ == "__main__":
    main()
