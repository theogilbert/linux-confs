[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.map

# pandas.CategoricalIndex.map

## `CategoricalIndex.map(mapper, na_action=None)`

Map values using input an input mapping or function.

Maps the values (their categories, not the codes) of the index to new categories. If the mapping correspondence is one-to-one the result is a [`CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex) which has the same order property as the original, otherwise an [`Index`](pandas.Index.md#pandas.Index) is returned.

If a *dict* or [`Series`](pandas.Series.md#pandas.Series) is used any unmapped category is mapped to *NaN*. Note that if this happens an [`Index`](pandas.Index.md#pandas.Index) will be returned.

**Parameters:**

**mapper** : function, dict, or Series

Mapping correspondence.

**Returns:**

**pandas.CategoricalIndex or pandas.Index**

Mapped index.

> **See also**
>
> **[`Index.map`](pandas.Index.map.md#pandas.Index.map)**
>
> Apply a mapping correspondence on an [`Index`](pandas.Index.md#pandas.Index).
>
> **[`Series.map`](pandas.Series.map.md#pandas.Series.map)**
>
> Apply a mapping correspondence on a [`Series`](pandas.Series.md#pandas.Series).
>
> **[`Series.apply`](pandas.Series.apply.md#pandas.Series.apply)**
>
> Apply more complex functions on a [`Series`](pandas.Series.md#pandas.Series).

**Examples**

```python
>>> idx = pd.CategoricalIndex(['a', 'b', 'c'])
>>> idx
CategoricalIndex(['a', 'b', 'c'], categories=['a', 'b', 'c'],
                  ordered=False, dtype='category')
>>> idx.map(lambda x: x.upper())
CategoricalIndex(['A', 'B', 'C'], categories=['A', 'B', 'C'],
                 ordered=False, dtype='category')
>>> idx.map({'a': 'first', 'b': 'second', 'c': 'third'})
CategoricalIndex(['first', 'second', 'third'], categories=['first',
                 'second', 'third'], ordered=False, dtype='category')
```

If the mapping is one-to-one the ordering of the categories is preserved:

```python
>>> idx = pd.CategoricalIndex(['a', 'b', 'c'], ordered=True)
>>> idx
CategoricalIndex(['a', 'b', 'c'], categories=['a', 'b', 'c'],
                 ordered=True, dtype='category')
>>> idx.map({'a': 3, 'b': 2, 'c': 1})
CategoricalIndex([3, 2, 1], categories=[3, 2, 1], ordered=True,
                 dtype='category')
```

If the mapping is not one-to-one an [`Index`](pandas.Index.md#pandas.Index) is returned:

```python
>>> idx.map({'a': 'first', 'b': 'second', 'c': 'first'})
Index(['first', 'second', 'first'], dtype='object')
```

If a *dict* is used, all unmapped categories are mapped to *NaN* and the result is an [`Index`](pandas.Index.md#pandas.Index):

```python
>>> idx.map({'a': 'first', 'b': 'second'})
Index(['first', 'second', nan], dtype='object')
```
