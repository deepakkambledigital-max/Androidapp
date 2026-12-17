#!/usr/bin/env python3
"""One-off copy converter: Hinglish UI strings -> Minglish (English + Marathi).

Only string/comment words are touched; Dart identifiers are ASCII-English words
that are not in this list. Longest phrases are replaced first.
"""
import glob
import re
import sys
import os

# (pattern, replacement). Patterns are regex applied case-insensitively.
RULES = [
    # Multi-word phrases first.
    (r"\bkam se kam\b", "kamit kami"),
    (r"\bke liye\b", "sathi"),
    (r"\bki liye\b", "sathi"),
    (r"\bliye\b", "sathi"),
    (r"\bke saath\b", "sobat"),
    (r"\bki saath\b", "sobat"),
    (r"\bsaath\b", "sobat"),
    (r"\bke baad\b", "nantar"),
    (r"\bki baad\b", "nantar"),
    (r"\bbaad\b", "nantar"),
    (r"\bhata di gayi\b", "kadhun takli"),
    (r"\bskip kar di gayi hain\b", "skip kelya aahet"),
    (r"\badd kar sakte hain\b", "add karu shakta"),
    (r"\bbhej sakte hain\b", "pathavu shakta"),
    (r"\bdekh sakte hain\b", "pahu shakta"),
    (r"\bkar sakte hain\b", "karu shakta"),
    (r"\bkar sakta hai\b", "karu shakto"),
    (r"\bnahi ho paya\b", "hou shakla nahi"),
    (r"\bnahi ho payi\b", "hou shakli nahi"),
    (r"\bnahi ho paye\b", "hou shakle nahi"),
    (r"\bho paya\b", "hou shakla"),
    (r"\bho payi\b", "hou shakli"),
    (r"\bho paye\b", "hou shakle"),
    (r"\bho payega\b", "hou shakel"),
    (r"\bho gaya hai\b", "zala aahe"),
    (r"\bho gayi hai\b", "zali aahe"),
    (r"\bho gaye hain\b", "zale aahet"),
    (r"\bho gaya\b", "zala"),
    (r"\bho gayi\b", "zali"),
    (r"\bho gaye\b", "zale"),
    (r"\bho jayegi\b", "hoil"),
    (r"\bho jayega\b", "hoil"),
    (r"\bho jayengi\b", "hotil"),
    (r"\bho jayenge\b", "hotil"),
    (r"\bho jati hai\b", "hoti"),
    (r"\bho jaati hai\b", "hoti"),
    (r"\bho jaata hai\b", "hoto"),
    (r"\bho jaate hain\b", "hotat"),
    (r"\bho rahi hain\b", "hot aahet"),
    (r"\bho rahi hai\b", "hot aahe"),
    (r"\bho raha hai\b", "hot aahe"),
    (r"\bho rahe hain\b", "hot aahet"),
    (r"\bho rahi\b", "hot"),
    (r"\bho raha\b", "hot"),
    (r"\bho rahe\b", "hot"),
    (r"\bkar rahi hai\b", "karat aahe"),
    (r"\bkar raha hai\b", "karat aahe"),
    (r"\bkar rahe hain\b", "karat aahet"),
    (r"\bkar rahi\b", "karat"),
    (r"\bkar raha\b", "karat"),
    (r"\bkar rahe\b", "karat"),
    (r"\brehti hain\b", "rahtat"),
    (r"\brehta hai\b", "rahto"),
    (r"\brehte hain\b", "rahtat"),
    (r"\brehti hai\b", "rahte"),
    (r"\bmil jayengi\b", "miltil"),
    (r"\bmil jayegi\b", "milel"),
    (r"\bmil jayega\b", "milel"),
    (r"\bmil gayi\b", "mili"),
    (r"\bmil gaya\b", "mila"),
    (r"\bmil gaye\b", "mile"),
    (r"\bdikhengi\b", "distil"),
    (r"\bdikhega\b", "disel"),
    (r"\bdikhegi\b", "disel"),
    (r"\bdikh rahi\b", "disat aahe"),
    (r"\bdikh raha\b", "disat aahe"),
    (r"\bban jayega\b", "hoil"),
    (r"\bban jayegi\b", "hoil"),
    (r"\bban gaya\b", "zala"),
    (r"\bban gayi\b", "zali"),
    (r"\bchahein to\b", "pahijel tar"),
    (r"\bchahein\b", "pahijel tar"),
    (r"\bhua hai\b", "zala aahe"),
    (r"\bhui hai\b", "zali aahe"),
    (r"\bhue hain\b", "zale aahet"),
    (r"\bkarte hain\b", "kartat"),
    (r"\bkarta hai\b", "karto"),
    (r"\bkarti hai\b", "karte"),
    (r"\bkoi bhi\b", "kuthlihi"),
    (r"\bnahi paaye\b", "zale nahi"),
    (r"\badd kar sakte\b", "add karu shakta"),

    # Pronouns / possessives.
    (r"\baapki\b", "tumchi"),
    (r"\baapka\b", "tumcha"),
    (r"\baapke\b", "tumche"),
    (r"\baapko\b", "tumhala"),
    (r"\baapne\b", "tumhi"),
    (r"\baap\b", "tumhi"),
    (r"\bapni\b", "tumchi"),
    (r"\bapna\b", "tumcha"),
    (r"\bapne\b", "tumche"),
    (r"\bmera\b", "maza"),
    (r"\bmeri\b", "mazi"),
    (r"\bmere\b", "mazya"),

    # Verbs.
    (r"\barein\b", "kara"),
    (r"\bkarein\b", "kara"),
    (r"\bkijiye\b", "kara"),
    (r"\bkaro\b", "kara"),
    (r"\bkarna\b", "karne"),
    (r"\bkarni\b", "karne"),
    (r"\bkarke\b", "karun"),
    (r"\bchunein\b", "nivda"),
    (r"\bdekhein\b", "paha"),
    (r"\bdekh\b", "pah"),
    (r"\bbhejein\b", "pathva"),
    (r"\bdabayein\b", "daba"),
    (r"\bdaalein\b", "takva"),
    (r"\bbatayein\b", "sanga"),
    (r"\bbataein\b", "sanga"),
    (r"\bdikhayein\b", "dakhav"),
    (r"\bdikhaya\b", "dakhavla"),
    (r"\bchahiye\b", "pahije"),
    (r"\bsakte\b", "shakta"),
    (r"\bsakta\b", "shakto"),
    (r"\bhoga\b", "hoil"),
    (r"\bhogi\b", "hoil"),
    (r"\bhonge\b", "hotil"),
    (r"\bmilegi\b", "milel"),
    (r"\bmilega\b", "milel"),
    (r"\bhua\b", "zala"),
    (r"\bhui\b", "zali"),
    (r"\bhue\b", "zale"),
    (r"\bgaya\b", "gela"),
    (r"\bgayi\b", "geli"),
    (r"\bgaye\b", "gele"),
    (r"\bdenge\b", "dil"),
    (r"\bhain\b", "aahet"),
    (r"\bhai\b", "aahe"),
    (r"\bdein\b", "dya"),
    (r"\brehta\b", "rahto"),
    (r"\brehti\b", "rahte"),
    (r"\brehte\b", "rahtat"),

    # Adjectives / adverbs / common words.
    (r"\bkoi\b", "kuthlihi"),
    (r"\bkuch\b", "kahi"),
    (r"\bsirf\b", "fakt"),
    (r"\baur\b", "aani"),
    (r"\blekin\b", "pan"),
    (r"\bbhi\b", "sudhha"),
    (r"\babhi\b", "aata"),
    (r"\bphir\b", "punha"),
    (r"\bwapas\b", "parat"),
    (r"\bbahut\b", "khup"),
    (r"\bzyada\b", "jasta"),
    (r"\bbina\b", "shivay"),
    (r"\baccha\b", "changla"),
    (r"\bachha\b", "changla"),
    (r"\bsahi\b", "barobar"),
    (r"\bgalat\b", "chook"),
    (r"\bkhud\b", "svatah"),
    (r"\bhar\b", "pratyek"),
    (r"\bjab\b", "jevha"),
    (r"\btab\b", "tevha"),
    (r"\byahan\b", "ithe"),
    (r"\bwahan\b", "tithe"),
    (r"\bkya\b", "kay"),
    (r"\bkaise\b", "kase"),
    (r"\bkyun\b", "ka"),
    (r"\bmatlab\b", "arth"),
    (r"\bnaya\b", "nava"),
    (r"\bnayi\b", "navi"),
    (r"\bnaye\b", "navin"),
    (r"\bpurani\b", "juni"),
    (r"\bpoori\b", "purni"),
    (r"\bpura\b", "purna"),
    (r"\bsabhi\b", "sagle"),
    (r"\bsaari\b", "sagli"),
    (r"\bsari\b", "sagli"),
    (r"\bsab\b", "sagle"),
    (r"\bhaan\b", "ho"),
    (r"\bya\b", "kiva"),

    # Postpositions. `ki` is left as-is: it is valid Marathi for "or/that".
    (r"\bke\b", "che"),
    (r"\bka\b", "cha"),
    (r"\bko\b", "la"),
    (r"\bse\b", "madun"),
    (r"\bpar\b", "var"),
]

PROTECTED = [
    ("contact me", "__CONTACT_ME__"),
    ("Contact me", "__CONTACT_ME_CAP__"),
    ("call me", "__CALL_ME__"),
    ("email me", "__EMAIL_ME__"),
]


def convert(text: str) -> str:
    for phrase, token in PROTECTED:
        text = text.replace(phrase, token)
    for pattern, repl in RULES:
        def sub(m):
            original = m.group(0)
            out = repl
            if original[:1].isupper():
                out = out[:1].upper() + out[1:]
            return out
        text = re.sub(pattern, sub, text, flags=re.IGNORECASE)
    # `me` -> madhe only when it is a standalone word (contact me protected).
    text = re.sub(r"\bme\b", "madhe", text, flags=re.IGNORECASE)
    for phrase, token in PROTECTED:
        text = text.replace(token, phrase)
    return text


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    files = glob.glob(os.path.join(root, "lib", "**", "*.dart"), recursive=True)
    for f in files:
        if "main.dart" in f:
            continue
        src = open(f, encoding="utf-8").read()
        out = convert(src)
        if out != src:
            open(f, "w", encoding="utf-8").write(out)
            print("converted", os.path.relpath(f, root))


if __name__ == "__main__":
    main()
