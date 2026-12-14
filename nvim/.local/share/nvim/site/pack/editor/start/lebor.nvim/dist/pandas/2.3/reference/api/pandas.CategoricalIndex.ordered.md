[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.ordered

# pandas.CategoricalIndex.ordered

## `property CategoricalIndex.ordered`

Whether the categories have an ordered relationship.

**Examples**

For [`pandas.Series`](pandas.Series.md#pandas.Series):

```python
>>> ser = pd.Series(['a', 'b', 'c', 'a'], dtype='category')
>>> ser.cat.ordered
False
```

```python
>>> raw_cat = pd.Categorical(['a', 'b', 'c', 'a'], ordered=True)
>>> ser = pd.Series(raw_cat)
>>> ser.cat.ordered
True
```

For [`pandas.Categorical`](pandas.Categorical.md#pandas.Categorical):

```python
>>> cat = pd.Categorical(['a', 'b'], ordered=True)
>>> cat.ordered
True
```

```python
>>> cat = pd.Categorical(['a', 'b'], ordered=False)
>>> cat.ordered
False
```

For [`pandas.CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex):

```python
>>> ci = pd.CategoricalIndex(['a', 'b'], ordered=True)
>>> ci.ordered
True
```

```python
>>> ci = pd.CategoricalIndex(['a', 'b'], ordered=False)
>>> ci.ordered
False
```
