[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.\_\_iter\_\_

# pandas.DataFrame.\_\_iter\_\_

## `DataFrame.__iter__()`

Iterate over info axis.

**Returns:**

**iterator**

Info axis as iterator.

**Examples**

```python
>>> df = pd.DataFrame({'A': [1, 2, 3], 'B': [4, 5, 6]})
>>> for x in df:
...     print(x)
A
B
```
