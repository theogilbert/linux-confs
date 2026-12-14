[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Index objects](../indexing.md) » [pandas.CategoricalIndex](pandas.CategoricalIndex.md) » pandas.CategoricalIndex.as_unordered

# pandas.CategoricalIndex.as_unordered

## `CategoricalIndex.as_unordered(*args, **kwargs)`

Set the Categorical to be unordered.

**Returns:**

**Categorical**

Unordered Categorical.

**Examples**

For [`pandas.Series`](pandas.Series.md#pandas.Series):

```python
>>> raw_cat = pd.Categorical(['a', 'b', 'c', 'a'], ordered=True)
>>> ser = pd.Series(raw_cat)
>>> ser.cat.ordered
True
>>> ser = ser.cat.as_unordered()
>>> ser.cat.ordered
False
```

For [`pandas.CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex):

```python
>>> ci = pd.CategoricalIndex(['a', 'b', 'c', 'a'], ordered=True)
>>> ci.ordered
True
>>> ci = ci.as_unordered()
>>> ci.ordered
False
```
