#!/usr/bin/env python3
"""Second-pass polish for Minglish copy after mechanical conversion."""
import glob
import os
import re

RULES = [
    (r"\bAage badhne var\b", "Pudhe janyasathi"),
    (r"\bterms madun sehmat\b", "terms shi sehmat"),
    (r"\bmadun sehmat hote aahet\b", "shi sehmat aahet"),
    (r"\bmadun sehmat\b", "shi sehmat"),
    (r"\bsehmat hote aahet\b", "sehmat aahet"),
    (r"\bclaim madun protected\b", "claim ne protected"),
    (r"\bclaim madun verify hota aahe\b", "claim ne verify hota aahe"),
    (r"\bnumber cha control\b", "number var control"),
    (r"\bche under\b", "khali"),
    (r"\bcha under\b", "khali"),
    (r"\btumche paas\b", "tumchya kade"),
    (r"\bmadun kam\b", "peksha kami"),
    (r"\bjaankari\b", "mahiti"),
    (r"\bkarne ki\b", "karne chi"),
    (r"\bki respect\b", "chi respect"),
    (r"\bki request\b", "chi request"),
    (r"\bki permission\b", "chi permission"),
    (r"\bki suvidha\b", "chi suvidha"),
    (r"\bki basic details\b", "chi basic details"),
    (r"\bki photos\b", "chi photos"),
    (r"\bki quality\b", "chi quality"),
    (r"\bki interest rate\b", "chi interest rate"),
    (r"\bki zaroorat\b", "chi garaj"),
    (r"\bki jagah\b", "chi jagah"),
    (r"\bnumber badlein\b", "number badla"),
    (r"\bthoda badal kar dobara try kara\b", "thode badalun punha try kara"),
    (r"\bnahi khul paya\b", "khul gela nahi"),
    (r"\bkhul paya\b", "khul gela"),
    (r"\bho shakta aahet\b", "ho shakta"),
    (r"\bshakta aahet\b", "shakta"),
    (r"\bdepend karte\b", "depend aste"),
    (r"\bja rahi aahe\b", "jaat aahe"),
    (r"\bchal raha aahe\b", "suru aahe"),
    (r"\bBhej rahe aahet\b", "Pathavat aahet"),
    (r"\bBhej rahe\b", "Pathavat"),
    (r"\bbhejenge\b", "pathavu"),
    (r"\bbhejne\b", "pathavne"),
    (r"\bbhejna\b", "pathavne"),
    (r"\bbheji\b", "pathavli"),
    (r"\bbheja\b", "pathavla"),
    (r"\bbhej\b", "pathav"),
    (r"\btaaki\b", "mhanun"),
    (r"\bisliye\b", "mhanun"),
    (r"\biski\b", "tyachi"),
    (r"\biske\b", "tyache"),
    (r"\biska\b", "tyacha"),
    (r"\bunka\b", "tyancha"),
    (r"\binka\b", "tyancha"),
    (r"\bwoh\b", "to"),
    (r"\bye\b", "he"),
    (r"\byeh\b", "he"),
    (r"\bjaati\b", "jaate"),
    (r"\bjaata\b", "jaato"),
    (r"\bkarenge\b", "karnar"),
    (r"\bwale\b", "aslelya"),
    (r"\bwala\b", "aslela"),
    (r"\bhum\b", "amhi"),
    (r"\bjahan tak\b", "jithe paryant"),
    (r"\bus\b", "tya"),
    (r"\bek jagah\b", "ekach thikani"),
]


def convert(text: str) -> str:
    for pattern, repl in RULES:
        def sub(m):
            original = m.group(0)
            out = repl
            if original[:1].isupper():
                out = out[:1].upper() + out[1:]
            return out
        text = re.sub(pattern, sub, text, flags=re.IGNORECASE)
    return text


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    for f in glob.glob(os.path.join(root, "lib", "**", "*.dart"), recursive=True):
        if f.endswith("lib/main.dart"):
            continue
        src = open(f, encoding="utf-8").read()
        out = convert(src)
        if out != src:
            open(f, "w", encoding="utf-8").write(out)
    print("polish done")


if __name__ == "__main__":
    main()
