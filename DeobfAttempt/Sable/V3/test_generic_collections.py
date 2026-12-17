import random
import unittest

from generic_collections import MinHeap, OrderedSet, stable_filter_into


class MinHeapTests(unittest.TestCase):
    def test_numeric_priorities_and_fifo_without_comparable_payloads(self):
        heap = MinHeap()
        first, second = {}, []
        heap.push(first, 1)
        heap.push(second, 1.0)
        heap.push('low', -float('inf'))
        heap.push('high', float('inf'))
        self.assertEqual(len(heap), 4)
        self.assertEqual(heap.peek(), 'low')
        self.assertEqual(heap.pop(), 'low')
        self.assertIs(heap.pop(), first)
        self.assertIs(heap.pop(), second)
        self.assertEqual(heap.pop(), 'high')
        self.assertEqual(len(heap), 0)

    def test_invalid_priorities_do_not_change_heap(self):
        heap = MinHeap()
        heap.push('existing', 10 ** 400)
        for priority, error in ((float('nan'), ValueError), ('2', TypeError), (True, TypeError)):
            with self.subTest(priority=priority), self.assertRaises(error):
                heap.push('invalid', priority)
        self.assertEqual(heap.pop(), 'existing')

    def test_empty(self):
        heap = MinHeap()
        for method in (heap.pop, heap.peek):
            with self.assertRaises(IndexError):
                method()

    def test_against_stable_sort(self):
        random_source = random.Random(12)
        items = [random_source.randrange(-5, 6) for _ in range(250)]
        heap = MinHeap()
        for number, priority in enumerate(items):
            heap.push(number, priority)
        self.assertEqual([heap.pop() for _ in items], sorted(range(len(items)), key=items.__getitem__))


class OrderedSetTests(unittest.TestCase):
    def test_predicate_and_reinsertion(self):
        ordered = OrderedSet()
        accepted_values = []

        def accept(value):
            accepted_values.append(value)
            return len(value) > 1

        self.assertTrue(ordered.add('aa', predicate=accept))
        self.assertFalse(ordered.add('aa', predicate=accept))
        self.assertFalse(ordered.add('x', predicate=accept))
        self.assertEqual(accepted_values, ['aa', 'x'])
        self.assertTrue(ordered.add('bb'))
        self.assertTrue(ordered.discard('aa'))
        self.assertFalse(ordered.discard('aa'))
        self.assertTrue(ordered.add('aa'))
        self.assertIn('aa', ordered)
        self.assertNotIn('x', ordered)
        self.assertEqual(len(ordered), 2)
        self.assertEqual(list(ordered), ['bb', 'aa'])

    def test_ordinary_python_equality(self):
        ordered = OrderedSet()
        self.assertTrue(ordered.add(1))
        self.assertFalse(ordered.add(True))
        self.assertIs(type(next(iter(ordered))), int)

    def test_hash_failure_is_not_an_absent_key(self):
        class BrokenHash:
            def __hash__(self):
                raise KeyError('failed to hash')

        ordered = OrderedSet()
        ordered.add(1)
        with self.assertRaisesRegex(KeyError, 'failed to hash'):
            ordered.discard(BrokenHash())


class PrefixFilterTests(unittest.TestCase):
    def test_aliased_source_preserves_unwritten_tail(self):
        values = [1, 2, 3, 4]
        self.assertEqual(stable_filter_into(values, values, lambda n: n % 2 == 0), 2)
        self.assertEqual(values, [2, 4, 3, 4])

    def test_iterator_and_growth_then_zero_matches(self):
        output = [0]
        self.assertEqual(stable_filter_into(iter([1, 2, 3]), output, lambda n: n != 2), 2)
        self.assertEqual(output, [1, 3])
        self.assertEqual(stable_filter_into([4], output, lambda n: False), 0)
        self.assertEqual(output, [1, 3])

    def test_predicate_failure_leaves_output_untouched(self):
        output = [None, None]

        def accept(n):
            if n == 2:
                raise RuntimeError('predicate failed')
            return True

        with self.assertRaisesRegex(RuntimeError, 'predicate failed'):
            stable_filter_into([1, 2], output, accept)
        self.assertEqual(output, [None, None])

    def test_consumed_source_is_not_rolled_back_when_predicate_fails(self):
        heap = MinHeap()
        for value, priority in (('later', 3), ('first', 1), ('fail', 2)):
            heap.push(value, priority)

        def drain():
            while heap:
                yield heap.pop()

        def select(item):
            if item == 'fail':
                raise ValueError('unsupported selection')
            return True

        output = ['old']
        with self.assertRaisesRegex(ValueError, 'unsupported selection'):
            stable_filter_into(drain(), output, select)
        self.assertEqual(output, ['old'])
        self.assertEqual(len(heap), 1)
        self.assertEqual(heap.pop(), 'later')


if __name__ == '__main__':
    unittest.main()
