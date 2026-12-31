"""Checks the generated world. Returns a list of problems; empty means good."""
YEAR = 365

def validate(data):
    errors = []
    people = {p["key"]: p for p in data["people"]}
    seen = {}
    for p in data["people"]:
        twin = (p["name"], p["birth"])
        if twin in seen:
            errors.append(f"duplicate person: {p['name']} ({seen[twin]}, {p['key']})")
        seen[twin] = p["key"]
        for role in ("father", "mother"):
            parent = people.get(p.get(role))
            if not parent:
                continue
            link = f"{p['name']} / {role} {parent['name']}"
            if p["birth"] <= parent["birth"]:
                errors.append(f"child born before parent: {link}")
            elif p["birth"] - parent["birth"] < 12 * YEAR:
                errors.append(f"parent too young: {link}")
            grace = 280 if role == "father" else 1
            if parent["death"] and p["birth"] > parent["death"] + grace:
                errors.append(f"parent dead before birth: {link}")
    titles = {t["key"]: t for t in data["titles"]}
    for t in data["titles"]:
        holder = people.get(t.get("holder"))
        if not holder or holder["death"]:
            errors.append(f"title without holder: {t['key']}")
        chain, up = {t["key"]}, t.get("liege")
        while up:
            if up in chain:
                errors.append(f"liege cycle at {t['key']}")
                break
            chain.add(up)
            up = titles[up].get("liege")
    for province in data["provinces"]:
        if not province["neighbours"] and not province["coastal"]:
            errors.append(f"isolated land province without sea link: {province['name']}")
    return errors
