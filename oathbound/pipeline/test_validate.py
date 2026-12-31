import unittest, datetime
from validate import validate

def day(y, m=1, d=1):
    return datetime.date(y, m, d).toordinal() + 1721425

def person(key, born, died=0, father=None, mother=None, name=None, sex="m"):
    return {"key": key, "name": name or key, "sex": sex, "birth": day(born),
            "death": day(died) if died else 0, "father": father, "mother": mother}

def world(people=None, titles=None, provinces=None):
    return {"people": people or [person("a", 1030)],
            "titles": titles or [{"key": "t", "holder": "a"}],
            "provinces": provinces or []}

class Validate(unittest.TestCase):
    def assert_error(self, data, text):
        errors = validate(data)
        self.assertTrue(any(text in e for e in errors), errors)

    def test_good_world_passes(self):
        self.assertEqual(validate(world()), [])

    def test_child_born_before_parent(self):
        self.assert_error(world([person("a", 1030), person("c", 1020, father="a")]), "before parent")

    def test_parent_too_young(self):
        self.assert_error(world([person("a", 1030), person("c", 1038, father="a")]), "too young")

    def test_parent_dead_long_before_birth(self):
        self.assert_error(world([person("a", 1000, 1030), person("c", 1035, father="a")]), "dead before")
        self.assert_error(world([person("a", 1000, 1030, sex="f"), person("c", 1031, mother="a")]), "dead before")

    def test_title_without_living_holder(self):
        self.assert_error(world(titles=[{"key": "t", "holder": "nobody"}]), "without holder")
        self.assert_error(world([person("a", 1000, 1050)]), "without holder")

    def test_liege_cycle(self):
        titles = [{"key": "x", "holder": "a", "liege": "y"}, {"key": "y", "holder": "a", "liege": "x"}]
        self.assert_error(world(titles=titles), "liege cycle")

    def test_isolated_land_province(self):
        lonely = {"id": 1, "name": "Lonely", "neighbours": [], "coastal": False}
        self.assert_error(world(provinces=[lonely]), "isolated")
        self.assertEqual(validate(world(provinces=[dict(lonely, coastal=True)])), [])

    def test_duplicate_people(self):
        self.assert_error(world([person("a", 1030, name="X"), person("b", 1030, name="X")]), "duplicate")

if __name__ == "__main__":
    unittest.main()
