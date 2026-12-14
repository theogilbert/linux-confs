[pandas 2.3.3 documentation](../../index.md) » [API reference](../index.md) » [DataFrame](../frame.md) » pandas.DataFrame.shape

# pandas.DataFrame.shape

## `property DataFrame.shape`

Return a tuple representing the dimensionality of the DataFrame.

> **See also**
>
> **`ndarray.shape`**
>
> Tuple of array dimensions.

**Examples**

```python
>>> df = pd.DataFrame({'col1': [1, 2], 'col2': [3, 4]})
>>> df.shape
(2, 2)
```

```python
>>> df = pd.DataFrame({'col1': [1, 2], 'col2': [3, 4],
...                    'col3': [5, 6]})
>>> df.shape
(2, 3)
```
