import json
import sys


def failed_cases(node, path):
    name = node.get("name", "")
    here = path + [name]
    if node.get("nodeType") == "Test Case" and node.get("result") == "Failed":
        messages = [
            child.get("name", "")
            for child in node.get("children", [])
            if child.get("nodeType") == "Failure Message"
        ]
        yield " / ".join(here[-3:]), messages or ["failed"]
    for child in node.get("children", []):
        yield from failed_cases(child, here)


def escaped(text):
    return text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def main():
    with open(sys.argv[1]) as file:
        results = json.load(file)
    failures = [case for root in results.get("testNodes", []) for case in failed_cases(root, [])]
    for test, messages in failures:
        for message in messages:
            print(f"::error title={escaped(test)}::{escaped(message)}")
    if not failures:
        print("::error::Tests failed before any test case reported a result")


main()
