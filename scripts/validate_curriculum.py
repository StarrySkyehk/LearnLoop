#!/usr/bin/env python3
"""Static validator for LearnLoop DSE Math curriculum JSONs and iOS 16 Swift sources."""

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CURRICULUM_DIR = os.path.join(ROOT, "LearnLoop", "Resources", "Curriculum")
SWIFT_DIR = os.path.join(ROOT, "LearnLoop")
TESTS_DIR = os.path.join(ROOT, "LearnLoopTests")

ALLOWED_COLORS = {"amber", "blue", "emerald", "indigo", "purple", "teal", "rose", "orange"}
ALLOWED_STAGES = {"zeroBase", "secureTwo", "pushThree"}
FORBIDDEN_IOS17_APIS = [
    "@Observable",
    "ContentUnavailableView",
    ".symbolEffect",
    "MeshGradient",
    ".containerRelativeFrame",
    ".scrollTargetBehavior",
    ".navigationDestination(item:",
]

errors = []


def err(msg: str) -> None:
    errors.append(msg)


def validate_curriculum() -> None:
    seen_module_ids = set()
    seen_question_ids = set()

    for order in range(13):
        filename = f"module_{order:02d}.json"
        path = os.path.join(CURRICULUM_DIR, filename)
        if not os.path.isfile(path):
            err(f"Missing curriculum file: {path}")
            continue

        try:
            with open(path, "r", encoding="utf-8") as f:
                mod = json.load(f)
        except Exception as exc:
            err(f"{filename}: invalid JSON: {exc}")
            continue

        if mod.get("order") != order:
            err(f"{filename}: expected order={order}, got {mod.get('order')}")
        mid = mod.get("id", "")
        if not mid or mid in seen_module_ids:
            err(f"{filename}: missing or duplicate module id '{mid}'")
        seen_module_ids.add(mid)

        if mod.get("stage") not in ALLOWED_STAGES:
            err(f"{filename}: invalid stage '{mod.get('stage')}'")
        if mod.get("accentColorName") not in ALLOWED_COLORS:
            err(f"{filename}: invalid accentColorName '{mod.get('accentColorName')}'")

        lessons = mod.get("lessons", [])
        if len(lessons) < 3:
            err(f"{filename}: expected >= 3 lessons, got {len(lessons)}")

        examples = mod.get("workedExamples", [])
        if len(examples) < 3:
            err(f"{filename}: expected >= 3 workedExamples, got {len(examples)}")
        for ex in examples:
            steps = ex.get("steps", [])
            if len(steps) < 2:
                err(f"{filename} ({ex.get('id')}): expected >= 2 steps")
            for st in steps:
                if not st.get("plainExplanation", "").strip():
                    err(f"{filename} ({st.get('id')}): empty plainExplanation")
                if not st.get("ultraBasicNote", "").strip():
                    err(f"{filename} ({st.get('id')}): empty ultraBasicNote")

        questions = mod.get("practiceQuestions", [])
        if len(questions) < 5:
            err(f"{filename}: expected >= 5 practiceQuestions, got {len(questions)}")
        for q in questions:
            qid = q.get("id", "")
            if not qid or qid in seen_question_ids:
                err(f"{filename}: missing or duplicate question id '{qid}'")
            seen_question_ids.add(qid)
            opts = q.get("options", [])
            diags = q.get("wrongOptionDiagnoses", [])
            cidx = q.get("correctIndex")
            if len(opts) != 4:
                err(f"{filename} ({qid}): expected 4 options, got {len(opts)}")
            if len(diags) != 4:
                err(f"{filename} ({qid}): expected 4 wrongOptionDiagnoses, got {len(diags)}")
            if not isinstance(cidx, int) or not (0 <= cidx < 4):
                err(f"{filename} ({qid}): invalid correctIndex {cidx}")
            if len(q.get("solutionSteps", [])) < 3:
                err(f"{filename} ({qid}): expected >= 3 solutionSteps")

    cheat_path = os.path.join(CURRICULUM_DIR, "cheatsheet.json")
    if not os.path.isfile(cheat_path):
        err("Missing cheatsheet.json")
    else:
        try:
            with open(cheat_path, "r", encoding="utf-8") as f:
                sheet = json.load(f)
            for key in ("formulaGroups", "calculatorGuides", "examStrategies"):
                if not sheet.get(key):
                    err(f"cheatsheet.json: empty {key}")
        except Exception as exc:
            err(f"cheatsheet.json: invalid JSON: {exc}")


def strip_strings_and_comments(src: str) -> str:
    """Roughly strip comments and string literals to check balanced braces/parens/brackets."""
    out = []
    i = 0
    n = len(src)
    while i < n:
        ch = src[i]
        if ch == "/" and i + 1 < n and src[i + 1] == "/":
            while i < n and src[i] != "\n":
                i += 1
            continue
        if ch == "/" and i + 1 < n and src[i + 1] == "*":
            i += 2
            while i + 1 < n and not (src[i] == "*" and src[i + 1] == "/"):
                i += 1
            i += 2
            continue
        if src[i : i + 3] == '"""':
            i += 3
            while i + 2 < n and src[i : i + 3] != '"""':
                i += 1
            i += 3
            continue
        if ch == '"':
            i += 1
            while i < n:
                if src[i] == "\\":
                    i += 2
                    continue
                if src[i] == '"':
                    i += 1
                    break
                i += 1
            continue
        out.append(ch)
        i += 1
    return "".join(out)


def validate_swift_files() -> None:
    swift_files = []
    for folder in (SWIFT_DIR, TESTS_DIR):
        for root_dir, _, files in os.walk(folder):
            for name in files:
                if name.endswith(".swift"):
                    swift_files.append(os.path.join(root_dir, name))

    if not swift_files:
        err("No Swift files found!")
        return

    pairs = {"{": "}", "(": ")", "[": "]"}
    closing = {"}": "{", ")": "(", "]": "["}

    for path in sorted(swift_files):
        rel = os.path.relpath(path, ROOT)
        with open(path, "r", encoding="utf-8") as f:
            src = f.read()

        for forbidden in FORBIDDEN_IOS17_APIS:
            if forbidden in src:
                err(f"{rel}: contains forbidden iOS 17+ API '{forbidden}'")

        if "uiColor:" in src and "import UIKit" not in src:
            err(f"{rel}: uses Color(uiColor:) without 'import UIKit'")

        # Check 2-argument .onChange(of: ...) { a, b in
        if re.search(r"\.onChange\s*\([^)]+\)\s*\{\s*[A-Za-z_]\w*\s*,\s*[A-Za-z_]\w*\s+in", src):
            err(f"{rel}: uses iOS 17+ 2-argument .onChange closure")

        stripped = strip_strings_and_comments(src)
        stack = []
        for ch in stripped:
            if ch in pairs:
                stack.append(ch)
            elif ch in closing:
                if not stack or stack[-1] != closing[ch]:
                    err(f"{rel}: unbalanced delimiter '{ch}'")
                    break
                stack.pop()
        if stack:
            err(f"{rel}: unclosed delimiter(s) {stack}")


def main() -> None:
    validate_curriculum()
    validate_swift_files()
    if errors:
        print("Validation FAILED:")
        for e in errors:
            print(f"  - {e}")
        sys.exit(1)
    print("All 13 curriculum modules, cheatsheet.json, and Swift source checks PASSED!")


if __name__ == "__main__":
    main()
