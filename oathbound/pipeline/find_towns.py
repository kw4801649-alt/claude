"""Keeps only candidate towns Wikidata knows within 0.4 degrees of where we put them.
Writes towns.tsv: name, lon, lat (Wikidata's), realm, Wikidata id."""
import re
from fetch_people import HERE, sparql, qid
from towns_candidates import CANDIDATES

def main():
    wanted = []
    for line in CANDIDATES.strip().splitlines():
        owner, towns = line.split(": ", 1)
        for town in towns.split("/"):
            name, lon, lat = town.rsplit(" ", 2)
            wanted.append((name, float(lon), float(lat), owner))
    wanted = [w for w in wanted if abs(w[1]) <= 180]
    found = {}
    for start in range(0, len(wanted), 40):
        batch = wanted[start:start + 40]
        # Names with two words may be "Name Modernname": try the first word too.
        labels = {l for n, *_ in batch for l in (n, n.split(" ")[0] if " " in n else n)}
        values = " ".join(f'"{l}"@en' for l in sorted(labels))
        rows = sparql(f"""SELECT ?l ?p ?c WHERE {{ VALUES ?l {{ {values} }}
          {{ ?p rdfs:label ?l }} UNION {{ ?p skos:altLabel ?l }} ?p wdt:P625 ?c. }}""")
        for r in rows:
            m = re.match(r"Point\((\S+) (\S+)\)", r["c"]["value"])
            if m:
                found.setdefault(r["l"]["value"], []).append((float(m[1]), float(m[2]), qid(r["p"])))
        print(start + len(batch), "/", len(wanted), flush=True)
    out, missing = [], []
    for name, lon, lat, owner in wanted:
        near = []
        for label in (name, name.split(" ")[0]):
            near = sorted(((abs(x - lon) + abs(y - lat), int(q[1:]), x, y, q) for x, y, q in found.get(label, [])
                           if abs(x - lon) < .4 and abs(y - lat) < .4))
            if near:
                break
        if near:
            _, _, x, y, q = near[0]
            out.append(f"{name}\t{x:.3f}\t{y:.3f}\t{owner}\t{q}")
        else:
            missing.append(name)
    (HERE / "towns.tsv").write_text("# name\tlon\tlat\trealm\twikidata\n" + "\n".join(out) + "\n")
    print(len(out), "checked;", len(missing), "not found:", ", ".join(missing))

if __name__ == "__main__":
    main()
