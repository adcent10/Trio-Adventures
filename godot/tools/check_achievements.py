#!/usr/bin/env python3
"""1.0 check: every achievement in scripts/achievements.gd can actually be unlocked.
For each "when" it looks for code that triggers it:
  flag:X        -> set_flag("X") anywhere (or a set_flag with a "prefix_%s" pattern that can make X)
  progress:X    -> X is an id in progress_data.gd AND unlock("X") / an unlock with a pattern that can make X
  count:K:N     -> bump("K")
  manual        -> achieve("<id>") or ach.give("<id>")
  all:a,b,...   -> each id is a progress id that something unlocks
  pct:100       -> fine if every progress id is unlockable (reported separately)
Run: python3 godot/tools/check_achievements.py   (prints ACH CHECK: ALL OK or the unreachable ones)
"""
import os, re, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SRC = ""
for d, _, files in os.walk(os.path.join(ROOT, "scripts")):
    for f in files:
        if f.endswith(".gd"):
            SRC += open(os.path.join(d, f), encoding="utf-8").read() + "\n"
ACH = open(os.path.join(ROOT, "scripts", "achievements.gd"), encoding="utf-8").read()
PROG = open(os.path.join(ROOT, "scripts", "progress_data.gd"), encoding="utf-8").read()
CODE = SRC.replace(ACH, "")   # achievements.gd mentions every id itself

progress_ids = set(re.findall(r'^\s*\[\s*"([a-z0-9_]+)"', PROG, re.M))
flag_to_pid = dict(re.findall(r'"([A-Za-z0-9_]+)":\s*"([a-z0-9_]+)"', PROG.split("const FLAGS")[1].split("}")[0])) if "const FLAGS" in PROG else {}
pid_flags = {}
for f, pid in flag_to_pid.items():
    pid_flags.setdefault(pid, []).append(f)
item_ids = set(re.findall(r'"id":\s*"([a-z0-9_]+)"', SRC)) | set(re.findall(r'"([a-z0-9_]+)":\s*\{', SRC))

def called(func, key):
    """func("key") literally, or func("pre%s...") / func("pre" + x) that could build key."""
    if re.search(r'%s\(\s*"%s"' % (func, re.escape(key)), CODE):
        return True
    for pat in re.findall(r'%s\(\s*"([^"]*%%[sd][^"]*)"' % func, CODE):
        rx = "^" + re.escape(pat).replace("%s", ".+").replace("%d", r"\d+").replace(r"\%s", ".+").replace(r"\%d", r"\d+") + "$"
        if re.match(rx, key):
            return True
    for pre in re.findall(r'%s\(\s*"([a-zA-Z0-9_]+)"\s*\+' % func, CODE):
        if key.startswith(pre):
            return True
    return False

def flag_set(name):
    return called(r"set_flag", name) or re.search(r'flags\[\s*"%s"\s*\]\s*=' % re.escape(name), CODE) is not None

def progress_unlock(pid):
    """Game.unlock(pid) happens if: called directly, a story choice has "outcome": pid, a FLAGS flag maps to it,
    or it's quest_<id> and something finishes that quest. (Ids outside ITEMS still fire achievements.)"""
    if called(r"unlock", pid):
        return True, ""
    if re.search(r'"outcome":\s*"%s"' % re.escape(pid), CODE):
        return True, ""
    for f in pid_flags.get(pid, []):
        if flag_set(f):
            return True, ""
    if pid.startswith("quest_") and (called(r"finish_quest", pid[6:]) or re.search(r'finish_quest\(', CODE) and re.search(r'"%s"' % re.escape(pid[6:]), CODE)):
        return True, ""
    return False, "nothing unlocks it (no unlock/outcome/flag/quest)"

bad = []
entries = re.findall(r'\{\s*"id":\s*"([^"]+)"[^{}]*?"when":\s*"([^"]+)"', ACH)   # entries can span lines
for aid, when in entries:
    kind, _, rest = when.partition(":")
    if kind == "flag":
        if not flag_set(rest):
            bad.append((aid, when, "no set_flag(\"%s\")" % rest))
    elif kind == "progress":
        ok, why = progress_unlock(rest)
        if not ok:
            bad.append((aid, when, why))
    elif kind == "count":
        key = rest.split(":")[0]
        dynamic = re.search(r'bump\(\s*(it|ev)\[', CODE) is not None   # inventory/battle bump the used item's id
        if not (called(r"bump", key) or (dynamic and key in item_ids)):
            bad.append((aid, when, "no bump(\"%s\")" % key))
    elif kind == "manual":
        if not (called(r"achieve", aid) or called(r"give", aid)):
            bad.append((aid, when, "no achieve(\"%s\")" % aid))
    elif kind == "all":
        for pid in rest.split(","):
            ok, why = progress_unlock(pid)
            if not ok:
                bad.append((aid, when, "%s: %s" % (pid, why)))
    elif kind == "pct":
        pass
    else:
        bad.append((aid, when, "unknown trigger kind"))

unreach = [p for p in sorted(progress_ids) if not progress_unlock(p)[0]]
print("achievements checked:", len(entries))
for b in bad:
    print("UNREACHABLE %s (%s): %s" % b)
if unreach:
    print("PCT:100 at risk, progress ids nothing unlocks:", ", ".join(unreach))
print("ACH CHECK: ALL OK" if not bad and not unreach else "ACH CHECK: %d problems" % (len(bad) + (1 if unreach else 0)))
sys.exit(1 if bad or unreach else 0)
