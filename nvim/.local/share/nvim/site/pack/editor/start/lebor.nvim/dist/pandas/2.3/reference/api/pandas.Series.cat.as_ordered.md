[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [Series](../series.md) » pandas.Series.cat.as_ordered

# pandas.Series.cat.as_ordered

## `Series.cat.as_ordered(*args, **kwargs)`

Set the Categorical to be ordered.

**Returns:**

**Categorical**

Ordered Categorical.

**Examples**

For [`pandas.Series`](pandas.Series.md#pandas.Series):

```python
>>> ser = pd.Series(['a', 'b', 'c', 'a'], dtype='category')
>>> ser.cat.ordered
False
>>> ser = ser.cat.as_ordered()
>>> ser.cat.ordered
True
```

For [`pandas.CategoricalIndex`](pandas.CategoricalIndex.md#pandas.CategoricalIndex):

```python
>>> ci = pd.CategoricalIndex(['a', 'b', 'c', 'a'])
>>> ci.ordered
False
>>> ci = ci.as_ordered()
>>> ci.ordered
True
```
