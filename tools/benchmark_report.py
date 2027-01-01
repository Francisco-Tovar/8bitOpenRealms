"""Turns the output of tools/benchmark_builds.tscn into tables:
    python tools/benchmark_report.py main.txt [more.txt ...]
Seconds are averages over all repeats. "falls" are deaths per minute of the bot, "lost" is health lost per
minute, in full health bars."""
import json, sys, collections, math

rows = []
for path in sys.argv[1:]:
    for line in open(path, encoding="utf8", errors="ignore"):
        if line.startswith("BENCH {"):
            rows.append(json.loads(line[6:]))

groups = collections.defaultdict(list)
for r in rows:
    groups[(r["job"], r["name"], r["level"], r["weapon"], r["fight"])].append(r)

def mean(key, field):
    got = [r[field] for r in groups.get(key, [])]
    return sum(got) / len(got) if got else math.nan

def spread(key):
    got = [r["secs"] for r in groups.get(key, [])]
    if len(got) < 2: return math.nan
    m = sum(got) / len(got)
    return math.sqrt(sum((x - m) ** 2 for x in got) / (len(got) - 1) / len(got)) / m * 100

builds = sorted({k[:4] for k in groups}, key=lambda k: (k[0], k[1], k[2], k[3]))
print(f'{"job":<12}{"build":<44}{"lvl":>4} {"weapon":<11}{"boss s":>8}{"pack s":>8}{"±%":>5}{"falls":>7}{"lost":>6}{"casts":>7}')
for b in builds:
    boss, pack = b + ("boss",), b + ("packs",)
    print(f'{b[0]:<12}{b[1]:<44}{b[2]:>4} {b[3]:<11}{mean(boss, "secs"):>8.1f}{mean(pack, "secs"):>8.1f}{max(spread(boss), spread(pack)):>5.0f}'
          f'{(mean(boss, "falls") + mean(pack, "falls")) / 2:>7.1f}{(mean(boss, "lost") + mean(pack, "lost")) / 2:>6.1f}{mean(boss, "casts"):>7.0f}')
