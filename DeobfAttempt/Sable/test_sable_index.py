import unittest
from pathlib import Path
from sable_index import index_source, snippet


class IndexTests(unittest.TestCase):
    def test_fixture(self):
        source = '-- #7  Math\nFactory[7] = function(captures)\n    local x = captures[1]\n    return function()\n        return captures[2] + captures[x]\n    end\nend\nFactory[8] = forward\n'
        a, b = index_source(source)
        self.assertEqual((a.id, a.first_line, a.last_line, a.label), (7, 2, 7, 'Math'))
        self.assertEqual(a.capture_indices, {'captures': [1, 2]})
        self.assertTrue(a.dynamic_capture_index)
        self.assertEqual(b.alias, 'forward')
        self.assertEqual(snippet(source, b), 'Factory[8] = forward')

    def test_unclosed_and_duplicates(self):
        with self.assertRaises(ValueError):
            index_source('Factory[1] = function()\nFactory[2] = forward\n')
        with self.assertRaises(ValueError):
            index_source('Factory[1] = forward\nFactory[1] = forward\n')

    def test_v2(self):
        path = Path(__file__).with_name('Sable_combined_v2.luau')
        if not path.exists():
            self.skipTest('V2 module not next to test')
        entries = index_source(path.read_text(encoding='utf-8'))
        self.assertEqual(len(entries), 412)
        self.assertEqual(sum(e.alias is None for e in entries), 410)
        self.assertEqual(sum(not e.parameters and e.alias is None for e in entries), 117)
        self.assertEqual(next(e for e in entries if e.id == 0).label, 'table · clone · remove')
        self.assertEqual(next(e for e in entries if e.id == 7349).parameters, ('captures',))


if __name__ == '__main__':
    unittest.main()
