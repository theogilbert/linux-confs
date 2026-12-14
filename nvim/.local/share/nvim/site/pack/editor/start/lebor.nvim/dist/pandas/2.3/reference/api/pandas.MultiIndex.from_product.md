[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.MultiIndex](pandas.MultiIndex.md) » pandas.MultiIndex.from_product

# pandas.MultiIndex.from_product

## `classmethod MultiIndex.from_product(iterables, sortorder=None, names=<no_default>)`

Make a MultiIndex from the cartesian product of multiple iterables.

**Parameters:**

**iterables** : list / sequence of iterables

Each iterable has unique labels for each level of the index.

**sortorder** : int or None

Level of sortedness (must be lexicographically sorted by that level).

**names** : list / sequence of str, optional

Names for the levels in the index. If not explicitly provided, names will be inferred from the elements of iterables if an element has a name attribute.

**Returns:**

**MultiIndex**

> **See also**
>
> **[`MultiIndex.from_arrays`](pandas.MultiIndex.from_arrays.md#pandas.MultiIndex.from_arrays)**
>
> Convert list of arrays to MultiIndex.
>
> **[`MultiIndex.from_tuples`](pandas.MultiIndex.from_tuples.md#pandas.MultiIndex.from_tuples)**
>
> Convert list of tuples to MultiIndex.
>
> **[`MultiIndex.from_frame`](pandas.MultiIndex.from_frame.md#pandas.MultiIndex.from_frame)**
>
> Make a MultiIndex from a DataFrame.

**Examples**

```python
>>> numbers = [0, 1, 2]
>>> colors = ['green', 'purple']
>>> pd.MultiIndex.from_product([numbers, colors],
...                            names=['number', 'color'])
MultiIndex([(0,  'green'),
            (0, 'purple'),
            (1,  'green'),
            (1, 'purple'),
            (2,  'green'),
            (2, 'purple')],
           names=['number', 'color'])
```
